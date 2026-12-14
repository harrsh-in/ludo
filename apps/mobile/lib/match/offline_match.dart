// Offline match on this device: one human and three bots, or pass-and-play with 2–4 humans sharing the phone and bots in the empty seats, with the turn windows of TimedMatch (docs/product/turns.md) and bots that think before each roll and move (rules.md, Bots). No login, ads or network.
//
// Everything runs on match time. Each read first replays, in time order, every bot action and expired window that falls before now, each at its own moment. So a match left in the background or on a sleeping phone carries on exactly as if someone had watched it, however often the screen redraws.

import 'dart:math';

import '../rules/bot.dart';
import '../rules/engine.dart';
import 'clock.dart';
import 'timed_match.dart';

/// Human seats for a game of [players] on this phone, red first and clockwise; bots take the rest. Two players sit opposite, red and yellow, as at a real board.
Set<int> passAndPlaySeats(int players) => switch (players) {
  1 => {0},
  2 => {0, 2},
  3 => {0, 1, 2},
  4 => {0, 1, 2, 3},
  _ => throw RangeError.range(players, 1, Board.seats, 'players'),
};

/// Every token in its yard, red to roll. [humans] are the human seats; the others are bots.
GameState offlineStart({Set<int> humans = const {0}}) => GameState(
  turn: 0,
  phase: Phase.roll,
  die: 0,
  sixes: 0,
  seats: [
    for (var seat = 0; seat < Board.seats; seat++)
      Seat(
        kind: humans.contains(seat) ? SeatKind.human : SeatKind.bot,
        status: SeatStatus.playing,
        missed: 0,
        tokens: List.filled(Board.tokensPerSeat, Board.yard),
      ),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

/// A seat's last accepted roll. [serial] counts every accepted roll in the match, so the same number twice is still two rolls.
typedef SeatRoll = ({int die, int serial});

class OfflineMatch {
  /// [humans] are the seats played on this phone, bots the rest; [initial], when given, decides instead. [random] draws every die, for humans and bots alike, at the moment of the roll, and the bots' choices and pauses.
  OfflineMatch(MatchClock clock, {Set<int> humans = const {0}, Random? random, GameState? initial})
    : _clock = clock,
      _random = random ?? Random.secure(),
      _matchTime = _SteppedClock(clock.now) {
    _match = TimedMatch(initial ?? offlineStart(humans: humans), _matchTime);
    humanSeats = {
      for (var seat = 0; seat < Board.seats; seat++)
        if (_match.state.seats[seat].kind == SeatKind.human) seat,
    };
    humanSeat = humanSeats.first;
  }

  final MatchClock _clock;
  final Random _random;
  final _SteppedClock _matchTime;
  late final TimedMatch _match;

  /// Seats played on this phone, in seat order.
  late final Set<int> humanSeats;

  /// The first human seat: the one whose home is drawn bottom-left, named You when it is the only human.
  late final int humanSeat;

  /// Whether several humans share this phone (pass-and-play).
  bool get shared => humanSeats.length > 1;

  /// The human seat that may act now: the seat to move when a human plays it, otherwise [humanSeat], whose actions are then rejected as out of turn.
  int get actingSeat {
    final turn = state.turn;
    return humanSeats.contains(turn) ? turn : humanSeat;
  }

  /// Match time the bot to move acts, planned when its phase opens. Null on the human's turn or once the game has ended.
  Duration? _botAt;
  int _revision = 0;
  final List<SeatRoll?> _rolls = List.filled(Board.seats, null);
  int _rollSerial = 0;

  /// Each seat's last accepted roll, null before its first. The state forgets a die once the turn passes; the seat's die beside its home keeps showing it.
  List<SeatRoll?> get rolls {
    _catchUp();
    return List.unmodifiable(_rolls);
  }

  /// Counts every change of state: rolls, moves and expired windows.
  int get revision {
    _catchUp();
    return _revision;
  }

  GameState get state {
    _catchUp();
    return _match.state;
  }

  /// Whole seconds left in the current window, or null once the game has ended.
  int? get secondsLeft {
    _catchUp();
    return _match.secondsLeft;
  }

  /// The human to move rolls; the die is drawn now.
  ApplyResult roll() {
    _catchUp();
    return _accept(_rolled(actingSeat, _rollDie()));
  }

  /// The human to move moves [token] by the accepted die.
  ApplyResult move(int token) {
    _catchUp();
    return _accept(_match.move(actingSeat, token));
  }

  int _rollDie() => _random.nextInt(6) + 1;

  ApplyResult _rolled(int seat, int die) {
    final result = _match.roll(seat, die);
    if (result is Accepted) _rolls[seat] = (die: die, serial: ++_rollSerial);
    return result;
  }

  ApplyResult _accept(ApplyResult result) {
    if (result is Accepted) _changed();
    return result;
  }

  void _changed() {
    _revision++;
    _botAt = null;
  }

  /// Plays the match forward to the clock: the next bot action or deadline, one at a time, oldest first.
  void _catchUp() {
    final now = _clock.now;
    while (true) {
      final deadline = _match.deadline;
      if (deadline == null) break;
      final botAt = _planBot(deadline);
      final botFirst = botAt != null && botAt < deadline;
      final next = botFirst ? botAt : deadline;
      if (next > now) break;
      _matchTime.now = next;
      if (botFirst) {
        _botAct();
      } else {
        _match.expireDue();
      }
      _changed();
    }
    _matchTime.now = now;
  }

  Duration? _planBot(Duration deadline) {
    final state = _match.state;
    if (state.seats[state.turn].kind != SeatKind.bot) return null;
    final window = state.phase == Phase.roll ? rollWindow : moveWindow;
    return _botAt ??= deadline - window + thinkingPause(state, _random.nextDouble);
  }

  void _botAct() {
    final state = _match.state;
    final seat = state.turn;
    final result = state.phase == Phase.roll ? _rolled(seat, _rollDie()) : _match.move(seat, chooseBotToken(state, _random.nextDouble)!);
    if (result is Rejected) throw StateError('bot action rejected: ${result.reason.code}');
  }
}

/// Match time while catching up: held at each event in turn, then at the clock.
class _SteppedClock implements MatchClock {
  _SteppedClock(this.now);

  @override
  Duration now;
}
