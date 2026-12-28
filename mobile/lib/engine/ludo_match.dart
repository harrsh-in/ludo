import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/secure_rng.dart';

// The rules of a match (docs/LUDO_RULES.md). It never changes: a roll and a move give a new match.
class LudoMatch {
  const LudoMatch({
    required this.seats,
    required this.activeSeatIndex,
    this.consecutiveSixes = 0,
    this.die,
  });

  // Anyone may be first (user choice).
  factory LudoMatch.start(Iterable<Seat> seats) {
    final inTurnOrder = seats.toList()
      ..sort((first, second) => first.color.index - second.color.index);
    return LudoMatch(
      seats: inTurnOrder,
      activeSeatIndex: SecureGameRng.pickOne(inTurnOrder.asMap().keys),
    );
  }

  // The saved form of docs/LUDO_RULES.md section 9, also the one the server sends. A match that could not come from play is refused.
  factory LudoMatch.fromJson(Object? json) {
    if (json
        case {
          'schemaVersion': _schemaVersion,
          'activeSeatIndex': final int activeSeatIndex,
          'consecutiveSixes': final int consecutiveSixes,
          'lastDieValue': final int? die,
          'seats': final List<Object?> saved,
        }
        when saved.length == SeatColor.values.length) {
      final match = LudoMatch(
        seats: [
          for (final color in SeatColor.values)
            Seat.fromJson(saved[color.index], color),
        ],
        activeSeatIndex: activeSeatIndex,
        consecutiveSixes: consecutiveSixes,
        die: die,
      );
      if (match._isPossible) return match;
    }
    throw const FormatException('not a match');
  }

  static const _schemaVersion = 1;
  // This many 6s in a row lose the turn.
  static const _sixesToForfeit = 3;

  // The same players from the start: names, colors and bots.
  LudoMatch rematch() => LudoMatch.start([
    for (final seat in seats)
      Seat(color: seat.color, name: seat.name, isBot: seat.isBot),
  ]);

  // One per color, in turn order.
  final List<Seat> seats;
  final int activeSeatIndex;
  final int consecutiveSixes;
  // The roll that waits to be moved, or to pass the turn.
  final int? die;

  Seat get activeSeat => seats[activeSeatIndex];

  bool get isOver => seats.every((seat) => seat.isFinished);

  // Each token that [die] can move, with the steps it would reach.
  Map<int, int> get legalMoves => {
    if (die case final die? when consecutiveSixes < _sixesToForfeit)
      for (final (token, steps) in activeSeat.tokens.indexed)
        token: ?_targetOf(steps, die),
  };

  Map<String, Object?> toJson() => {
    'schemaVersion': _schemaVersion,
    'activeSeatIndex': activeSeatIndex,
    'consecutiveSixes': consecutiveSixes,
    'lastDieValue': die,
    'seats': seats,
  };

  // What [die] leads to. Null before a roll.
  RollOutcome? get outcome => switch (die) {
    null => null,
    _ when consecutiveSixes == _sixesToForfeit => RollOutcome.threeSixes,
    _ when legalMoves.isEmpty => RollOutcome.noMoves,
    _ => RollOutcome.canMove,
  };

  // The match with [value] rolled. The turn stays even when nothing can move, so that roll is saved until it was shown.
  LudoMatch roll(int value) {
    assert(die == null && !isOver, 'no roll is due');
    final isSix = value == dieSides;
    return _copy(
      seats: isSix
          ? _seatsWith(activeSeat.copyWith(sixes: activeSeat.sixes + 1))
          : seats,
      consecutiveSixes: isSix ? consecutiveSixes + 1 : 0,
      die: value,
    );
  }

  // Moves a token of [legalMoves], with all that follows: captures, places and whose roll is next.
  LudoMatch move(int token) {
    final target =
        legalMoves[token] ??
        (throw ArgumentError.value(token, 'token', 'cannot move'));
    final color = activeSeat.color;
    final cell = color.cellAt(target);
    final captureCell = cell == null || isSafeCell(cell) ? null : cell;
    final captured = captureCell == null
        ? 0
        : seats
              .where((seat) => seat.color != color)
              .fold(0, (sum, seat) => sum + seat.countAt(captureCell));
    final tokens = [...activeSeat.tokens]..[token] = target;
    final hasFinished = tokens.every((steps) => steps == homeSteps);
    final mover = activeSeat.copyWith(
      tokens: tokens,
      captures: activeSeat.captures + captured,
      rank: hasFinished ? _finishedIn(seats) + 1 : null,
    );
    var after = [
      for (final seat in _seatsWith(mover))
        seat.color == color || captureCell == null
            ? seat
            : seat.sentBackFrom(captureCell),
    ];
    // One player left: the last place is theirs and the match is over.
    if (_finishedIn(after) == after.length - 1) {
      after = [
        for (final seat in after)
          seat.isFinished ? seat : seat.copyWith(rank: after.length),
      ];
    }
    final moved = _copy(seats: after, consecutiveSixes: consecutiveSixes);
    final hasBonusRoll =
        !hasFinished &&
        (die == dieSides || captured > 0 || target == homeSteps);
    return hasBonusRoll || moved.isOver ? moved : moved.passTurn();
  }

  // What a match from play holds. The active seat is checked before anything reads it.
  bool get _isPossible {
    final places = [for (final seat in seats) ?seat.rank]..sort();
    return places.indexed.every((place) => place.$2 == place.$1 + 1) &&
        activeSeatIndex >= 0 &&
        activeSeatIndex < seats.length &&
        (isOver || !activeSeat.isFinished) &&
        consecutiveSixes >= 0 &&
        consecutiveSixes <= _sixesToForfeit &&
        switch (die) {
          null => consecutiveSixes < _sixesToForfeit,
          final die =>
            die >= 1 &&
                die <= dieSides &&
                (consecutiveSixes < _sixesToForfeit || die == dieSides),
        };
  }

  static int _finishedIn(List<Seat> seats) =>
      seats.where((seat) => seat.isFinished).length;

  static int? _targetOf(int steps, int die) {
    if (steps == yardSteps) return die == dieSides ? 0 : null;
    final target = steps + die;
    return target <= homeSteps ? target : null;
  }

  List<Seat> _seatsWith(Seat changed) => [
    for (final seat in seats) seat.color == changed.color ? changed : seat,
  ];

  // The next seat still playing, with no roll yet.
  LudoMatch passTurn() => LudoMatch(
    seats: seats,
    activeSeatIndex: Iterable.generate(
      seats.length,
      (offset) => (activeSeatIndex + offset + 1) % seats.length,
    ).firstWhere((index) => !seats[index].isFinished),
  );

  // The same turn. [die] is dropped unless given.
  LudoMatch _copy({
    required List<Seat> seats,
    required int consecutiveSixes,
    int? die,
  }) => LudoMatch(
    seats: seats,
    activeSeatIndex: activeSeatIndex,
    consecutiveSixes: consecutiveSixes,
    die: die,
  );
}
