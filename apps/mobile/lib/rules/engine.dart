// Pure Ludo rules engine. The spec is packages/rules/README.md and docs/product/rules.md; the shared fixtures in packages/rules/fixtures are the contract. No timing, randomness or I/O: dice are injected and a missed window is an `expire` command.

const int rulesVersion = 1;

/// Board geometry, identical to packages/rules/rules.json.
abstract final class Board {
  static const int seats = 4;
  static const int tokensPerSeat = 4;
  static const int trackLength = 52;
  static const List<int> startSquares = [0, 13, 26, 39];
  static const List<int> starSquares = [8, 21, 34, 47];
  static const int lastTrackStep = 50;
  static const int homeColumnLength = 5;
  static const int yard = -1;
  static const int home = 56;
}

const int _maxMissed = 5;
const int _maxSixes = 3;

enum SeatKind { human, bot }

enum SeatStatus { playing, finished, quit }

enum Phase { roll, move, ended }

enum RejectReason { notYourTurn, wrongPhase, illegalMove, notPlaying, gameOver }

extension RejectReasonCode on RejectReason {
  /// Wire name used by the fixtures and the server.
  String get code => switch (this) {
    RejectReason.notYourTurn => 'not_your_turn',
    RejectReason.wrongPhase => 'wrong_phase',
    RejectReason.illegalMove => 'illegal_move',
    RejectReason.notPlaying => 'not_playing',
    RejectReason.gameOver => 'game_over',
  };
}

class Seat {
  Seat({required this.kind, required this.status, required this.missed, required List<int> tokens}) : tokens = List.of(tokens);

  factory Seat.fromJson(Map<String, dynamic> json) => Seat(
    kind: SeatKind.values.byName(json['kind'] as String),
    status: SeatStatus.values.byName(json['status'] as String),
    missed: json['missed'] as int,
    tokens: (json['tokens'] as List).cast<int>(),
  );

  final SeatKind kind;
  SeatStatus status;
  int missed;
  List<int> tokens;

  Seat copy() => Seat(kind: kind, status: status, missed: missed, tokens: tokens);

  Map<String, dynamic> toJson() => {'kind': kind.name, 'status': status.name, 'missed': missed, 'tokens': List.of(tokens)};
}

class GameState {
  GameState({
    required this.turn,
    required this.phase,
    required this.die,
    required this.sixes,
    required List<Seat> seats,
    required List<int> finishOrder,
    required List<int> quitOrder,
    required List<int> places,
  }) : seats = seats.map((seat) => seat.copy()).toList(),
       finishOrder = List.of(finishOrder),
       quitOrder = List.of(quitOrder),
       places = List.of(places);

  factory GameState.fromJson(Map<String, dynamic> json) => GameState(
    turn: json['turn'] as int,
    phase: Phase.values.byName(json['phase'] as String),
    die: json['die'] as int,
    sixes: json['sixes'] as int,
    seats: (json['seats'] as List).map((seat) => Seat.fromJson(seat as Map<String, dynamic>)).toList(),
    finishOrder: (json['finishOrder'] as List).cast<int>(),
    quitOrder: (json['quitOrder'] as List).cast<int>(),
    places: (json['places'] as List).cast<int>(),
  );

  int turn;
  Phase phase;
  int die;
  int sixes;
  final List<Seat> seats;
  final List<int> finishOrder;
  final List<int> quitOrder;
  final List<int> places;

  GameState copy() => GameState(
    turn: turn,
    phase: phase,
    die: die,
    sixes: sixes,
    seats: seats,
    finishOrder: finishOrder,
    quitOrder: quitOrder,
    places: places,
  );

  Map<String, dynamic> toJson() => {
    'turn': turn,
    'phase': phase.name,
    'die': die,
    'sixes': sixes,
    'seats': [for (final seat in seats) seat.toJson()],
    'finishOrder': List.of(finishOrder),
    'quitOrder': List.of(quitOrder),
    'places': List.of(places),
  };
}

sealed class Command {
  const Command(this.seat);

  factory Command.fromJson(Map<String, dynamic> json) {
    final seat = json['seat'] as int;
    return switch (json['type']) {
      'roll' => RollCommand(seat, json['die'] as int),
      'move' => MoveCommand(seat, json['token'] as int),
      'expire' => ExpireCommand(seat),
      'leave' => LeaveCommand(seat),
      final type => throw FormatException('unknown command type $type'),
    };
  }

  final int seat;
}

final class RollCommand extends Command {
  const RollCommand(super.seat, this.die);
  final int die;
}

final class MoveCommand extends Command {
  const MoveCommand(super.seat, this.token);
  final int token;
}

final class ExpireCommand extends Command {
  const ExpireCommand(super.seat);
}

final class LeaveCommand extends Command {
  const LeaveCommand(super.seat);
}

sealed class Action {
  const Action(this.seat);
  final int seat;
  Map<String, dynamic> toJson();
}

final class RollAction extends Action {
  const RollAction(super.seat);

  @override
  Map<String, dynamic> toJson() => {'type': 'roll', 'seat': seat};
}

final class MoveAction extends Action {
  const MoveAction(super.seat, this.token);
  final int token;

  @override
  Map<String, dynamic> toJson() => {'type': 'move', 'seat': seat, 'token': token};
}

sealed class ApplyResult {
  const ApplyResult();
}

final class Accepted extends ApplyResult {
  const Accepted(this.state);
  final GameState state;
}

final class Rejected extends ApplyResult {
  const Rejected(this.reason);
  final RejectReason reason;
}

/// Board square of a token position, or null when the token is not on the shared track.
int? boardSquare(int seat, int position) {
  if (position < 0 || position > Board.lastTrackStep) return null;
  return (Board.startSquares[seat] + position) % Board.trackLength;
}

/// Whether a board square is a start or star square.
bool isSafeSquare(int square) => Board.startSquares.contains(square) || Board.starSquares.contains(square);

/// Position after moving by [die], or null when the move is not legal.
int? moveTarget(int position, int die) {
  if (position == Board.yard) return die == 6 ? 0 : null;
  if (position == Board.home) return null;
  final next = position + die;
  return next <= Board.home ? next : null;
}

/// Legal actions in canonical order: by seat, roll before move, then by token.
List<Action> legalActions(GameState state) {
  if (state.phase == Phase.ended) return const [];
  final seat = state.turn;
  if (state.seats[seat].status != SeatStatus.playing) return const [];
  if (state.phase == Phase.roll) return [RollAction(seat)];
  final tokens = state.seats[seat].tokens;
  return [
    for (var token = 0; token < tokens.length; token++)
      if (moveTarget(tokens[token], state.die) != null) MoveAction(seat, token),
  ];
}

void _passTurn(GameState state) {
  state.phase = Phase.roll;
  state.die = 0;
  state.sixes = 0;
  for (var step = 1; step <= Board.seats; step++) {
    final next = (state.turn + step) % Board.seats;
    if (state.seats[next].status == SeatStatus.playing) {
      state.turn = next;
      return;
    }
  }
}

int _progress(Seat seat) => seat.tokens.fold(0, (sum, position) => sum + position);

/// Ends the game when at most one seat or no human is still playing. Returns whether it ended.
bool _checkEnd(GameState state) {
  final playing = [
    for (var index = 0; index < state.seats.length; index++)
      if (state.seats[index].status == SeatStatus.playing) index,
  ];
  final humanPlaying = playing.any((index) => state.seats[index].kind == SeatKind.human);
  if (playing.length > 1 && humanPlaying) return false;
  playing.sort((a, b) {
    final byProgress = _progress(state.seats[b]).compareTo(_progress(state.seats[a]));
    return byProgress != 0 ? byProgress : a.compareTo(b);
  });
  state.phase = Phase.ended;
  state.die = 0;
  state.sixes = 0;
  state.places
    ..clear()
    ..addAll([...state.finishOrder, ...playing, ...state.quitOrder.reversed]);
  return true;
}

void _quit(GameState state, int seat) {
  final value = state.seats[seat];
  value.status = SeatStatus.quit;
  value.tokens = [];
  state.quitOrder.add(seat);
  if (_checkEnd(state)) return;
  if (state.turn == seat) _passTurn(state);
}

void _roll(GameState state, int seat, int die) {
  state.seats[seat].missed = 0;
  state.sixes = die == 6 ? state.sixes + 1 : 0;
  if (state.sixes == _maxSixes) {
    _passTurn(state);
    return;
  }
  state.phase = Phase.move;
  state.die = die;
  if (legalActions(state).isNotEmpty) return;
  if (die == 6) {
    state.phase = Phase.roll;
    state.die = 0;
  } else {
    _passTurn(state);
  }
}

void _move(GameState state, int seat, int token) {
  final mover = state.seats[seat];
  final die = state.die;
  final next = moveTarget(mover.tokens[token], die)!;
  mover.missed = 0;
  mover.tokens[token] = next;

  final square = boardSquare(seat, next);
  if (square != null && !isSafeSquare(square)) {
    for (var index = 0; index < state.seats.length; index++) {
      if (index == seat) continue;
      final other = state.seats[index];
      final here = [
        for (var t = 0; t < other.tokens.length; t++)
          if (boardSquare(index, other.tokens[t]) == square) t,
      ];
      if (here.length == 1) {
        other.tokens[here.single] = Board.yard;
      } else if (here.length > 1) {
        mover.tokens[token] = Board.yard;
      }
    }
  }

  if (mover.tokens.every((position) => position == Board.home)) {
    mover.status = SeatStatus.finished;
    state.finishOrder.add(seat);
    if (!_checkEnd(state)) _passTurn(state);
    return;
  }
  if (die == 6) {
    state.phase = Phase.roll;
    state.die = 0;
  } else {
    _passTurn(state);
  }
}

void _expire(GameState state, int seat) {
  final value = state.seats[seat];
  value.missed += 1;
  if (value.missed >= _maxMissed) {
    _quit(state, seat);
  } else {
    _passTurn(state);
  }
}

RejectReason? _check(GameState state, Command command) {
  if (state.phase == Phase.ended) return RejectReason.gameOver;
  if (state.seats[command.seat].status != SeatStatus.playing) return RejectReason.notPlaying;
  if (command is LeaveCommand) return null;
  if (command.seat != state.turn) return RejectReason.notYourTurn;
  if (command is RollCommand && state.phase != Phase.roll) return RejectReason.wrongPhase;
  if (command is MoveCommand) {
    if (state.phase != Phase.move) return RejectReason.wrongPhase;
    final tokens = state.seats[command.seat].tokens;
    if (command.token < 0 || command.token >= tokens.length || moveTarget(tokens[command.token], state.die) == null) {
      return RejectReason.illegalMove;
    }
  }
  return null;
}

/// Applies a command. Never mutates the input state.
ApplyResult apply(GameState state, Command command) {
  if (command is RollCommand && (command.die < 1 || command.die > 6)) {
    throw RangeError.range(command.die, 1, 6, 'die');
  }
  final reject = _check(state, command);
  if (reject != null) return Rejected(reject);
  final next = state.copy();
  switch (command) {
    case RollCommand(:final seat, :final die):
      _roll(next, seat, die);
    case MoveCommand(:final seat, :final token):
      _move(next, seat, token);
    case ExpireCommand(:final seat):
      _expire(next, seat);
    case LeaveCommand(:final seat):
      _quit(next, seat);
  }
  return Accepted(next);
}
