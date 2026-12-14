import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/match/clock.dart';
import 'package:ludo/match/timed_match.dart';
import 'package:ludo/rules/engine.dart';

class FakeClock implements MatchClock {
  @override
  Duration now = Duration.zero;

  void at(int seconds) => now = Duration(seconds: seconds);
}

GameState opening({List<int> red = const [-1, -1, -1, -1]}) => GameState(
  turn: 0,
  phase: Phase.roll,
  die: 0,
  sixes: 0,
  seats: [
    Seat(kind: SeatKind.human, status: SeatStatus.playing, missed: 0, tokens: red),
    for (var seat = 1; seat < Board.seats; seat++)
      Seat(kind: SeatKind.bot, status: SeatStatus.playing, missed: 0, tokens: const [-1, -1, -1, -1]),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

void main() {
  late FakeClock clock;
  setUp(() => clock = FakeClock());

  test('roll window opens for 20 s', () {
    final match = TimedMatch(opening(), clock);
    expect(match.deadline, const Duration(seconds: 20));
    expect(match.secondsLeft, 20);
    clock.now = const Duration(milliseconds: 100);
    expect(match.secondsLeft, 20, reason: 'rounded up');
    clock.now = const Duration(milliseconds: 19001);
    expect(match.secondsLeft, 1);
  });

  test('T1: no roll for 20 s is one missed turn with no move phase', () {
    final match = TimedMatch(opening(), clock);
    clock.now = const Duration(milliseconds: 19999);
    expect(match.state.turn, 0);
    clock.at(20);
    final state = match.state;
    expect(state.seats[0].missed, 1);
    expect(state.turn, 1);
    expect(state.phase, Phase.roll);
    expect(match.deadline, const Duration(seconds: 40), reason: 'next roll window opens at the missed deadline');
    expect(match.roll(0, 6), isA<Rejected>());
  });

  for (final (rolledAt, deadline) in [(4, 44), (18, 58)]) {
    test('T2: roll at $rolledAt s sets the move deadline at $deadline s', () {
      final match = TimedMatch(opening(red: const [0, -1, -1, -1]), clock);
      clock.at(rolledAt);
      expect(match.roll(0, 3), isA<Accepted>());
      expect(match.state.phase, Phase.move);
      expect(match.deadline, Duration(seconds: deadline));
    });
  }

  test('T3: no move for 40 s after a roll moves no piece and expires once', () {
    final match = TimedMatch(opening(red: const [0, 5, -1, -1]), clock);
    clock.at(4);
    match.roll(0, 6);
    clock.now = const Duration(milliseconds: 43999);
    expect(match.state.phase, Phase.move);
    clock.at(44);
    expect(match.expireDue(), 1);
    expect(match.expireDue(), 0);
    final state = match.state;
    expect(state.seats[0].tokens, [0, 5, -1, -1]);
    expect(state.seats[0].missed, 1);
    expect(state.turn, 1, reason: 'pending extra roll from the six is lost');
    expect(match.move(0, 1), isA<Rejected>());
  });

  test('an action exactly at the deadline is late', () {
    final match = TimedMatch(opening(), clock);
    clock.at(20);
    expect(match.roll(0, 6), isA<Rejected>());
    expect(match.state.seats[0].missed, 1);
  });

  test('accepted move and extra roll after a six each open a fresh window from acceptance', () {
    final match = TimedMatch(opening(red: const [0, -1, -1, -1]), clock);
    clock.at(3);
    match.roll(0, 6);
    clock.at(10);
    expect(match.move(0, 0), isA<Accepted>());
    expect(match.state.turn, 0, reason: 'six gives another roll');
    expect(match.deadline, const Duration(seconds: 30));
    clock.at(12);
    match.roll(0, 2);
    match.move(0, 0);
    expect(match.state.turn, 1);
    expect(match.deadline, const Duration(seconds: 32));
    expect(match.state.seats[0].missed, 0);
  });

  test('never pauses: a long absence expires each window at its own deadline', () {
    final match = TimedMatch(opening(), clock);
    clock.at(65);
    expect(match.expireDue(), 3);
    final state = match.state;
    expect([for (final seat in state.seats) seat.missed], [1, 1, 1, 0]);
    expect(state.turn, 3);
    expect(match.deadline, const Duration(seconds: 80));
  });

  test('five missed chances in a row make a quitter, then the windows continue without it', () {
    final match = TimedMatch(opening(), clock);
    // Every seat misses; seat 0 reaches five misses at the 17th deadline (340 s).
    clock.at(340);
    final state = match.state;
    expect(state.seats[0].status, isNot(SeatStatus.playing));
    expect(match.deadline, isNull, reason: 'the only human quit, so the game ended (Q6)');
    expect(state.phase, Phase.ended);
    expect(match.secondsLeft, isNull);
  });

  group('DeviceClock', () {
    test('counts time the stopwatch missed while the phone slept', () {
      var mono = Duration.zero;
      var wall = DateTime(2026, 12, 14, 10);
      final device = DeviceClock(monotonic: () => mono, wall: () => wall);
      mono += const Duration(seconds: 5);
      wall = wall.add(const Duration(seconds: 5));
      expect(device.now, const Duration(seconds: 5));
      mono += const Duration(seconds: 1);
      wall = wall.add(const Duration(seconds: 90));
      expect(device.now, const Duration(seconds: 95));
    });

    test('a wall clock set backwards never rewinds the match', () {
      var mono = Duration.zero;
      var wall = DateTime(2026, 12, 14, 10);
      final device = DeviceClock(monotonic: () => mono, wall: () => wall);
      mono += const Duration(seconds: 3);
      wall = wall.subtract(const Duration(hours: 1));
      expect(device.now, const Duration(seconds: 3));
      mono += const Duration(seconds: 2);
      wall = wall.add(const Duration(seconds: 2));
      expect(device.now, const Duration(seconds: 5));
    });

    test('runs on the real device clock', () {
      final device = DeviceClock();
      final first = device.now;
      expect(device.now, greaterThanOrEqualTo(first));
    });
  });
}
