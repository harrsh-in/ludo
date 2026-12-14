import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/rules/bot.dart';
import 'package:ludo/rules/engine.dart';

import 'timed_match_test.dart' show FakeClock;

/// Seeded dice that count every draw, so a test can see when a die was taken.
class CountingRandom implements Random {
  CountingRandom(int seed) : _inner = Random(seed);

  final Random _inner;
  int dice = 0;

  @override
  int nextInt(int max) {
    dice++;
    return _inner.nextInt(max);
  }

  @override
  double nextDouble() => _inner.nextDouble();

  @override
  bool nextBool() => _inner.nextBool();
}

GameState botToRoll() => offlineStart()..turn = 1;

/// The human acts [after] into each of their phases, playing the bot's choice; the clock steps by [step].
GameState playOut(
  OfflineMatch match,
  FakeClock clock, {
  Duration step = const Duration(milliseconds: 100),
  Duration after = const Duration(seconds: 2),
}) {
  Duration? humanSince;
  var lastRevision = -1;
  for (var i = 0; i < 200000; i++) {
    final state = match.state;
    if (state.phase == Phase.ended) return state;
    if (match.revision != lastRevision) {
      lastRevision = match.revision;
      humanSince = state.turn == match.humanSeat ? clock.now : null;
    }
    if (humanSince != null && clock.now - humanSince >= after) {
      final result = state.phase == Phase.roll ? match.roll() : match.move(chooseBotToken(state)!);
      expect(result, isA<Accepted>());
    }
    clock.now += step;
  }
  fail('match did not end');
}

void main() {
  late FakeClock clock;
  setUp(() => clock = FakeClock());

  test('G2: a match with one human and three bots plays from start to finish', () {
    final match = OfflineMatch(clock, random: Random(7));
    final end = playOut(match, clock);
    expect(end.phase, Phase.ended);
    expect(end.places.toSet(), {0, 1, 2, 3});
    expect(end.quitOrder, isEmpty, reason: 'nobody missed five windows');
    expect(end.seats.where((seat) => seat.status == SeatStatus.finished), isNotEmpty);
  });

  test('bots never let a window pass', () {
    final match = OfflineMatch(clock, random: Random(11));
    var lastRevision = 0;
    var since = Duration.zero;
    while (match.state.phase != Phase.ended) {
      final state = match.state;
      if (match.revision != lastRevision) {
        lastRevision = match.revision;
        since = clock.now;
      }
      if (state.turn == 0) {
        state.phase == Phase.roll ? match.roll() : match.move(chooseBotToken(state)!);
      } else {
        expect(clock.now - since, lessThanOrEqualTo(const Duration(seconds: 3)), reason: 'a bot acts within its pause');
      }
      clock.now += const Duration(milliseconds: 50);
    }
    expect(match.state.seats.every((seat) => seat.status != SeatStatus.quit), isTrue);
  });

  test('a bot pauses before it rolls', () {
    final match = OfflineMatch(clock, random: Random(1), initial: botToRoll());
    clock.now = const Duration(milliseconds: 699);
    expect(match.revision, 0, reason: 'shortest roll pause is 0.7 s');
    clock.now = const Duration(milliseconds: 1500);
    expect(match.revision, greaterThan(0), reason: 'longest roll pause is 1.5 s');
  });

  test('G3: a bot\'s die is drawn only when it rolls, never ahead', () {
    final random = CountingRandom(3);
    final match = OfflineMatch(clock, random: random, initial: botToRoll());
    clock.now = const Duration(milliseconds: 699);
    expect(match.revision, 0);
    expect(random.dice, 0, reason: 'no die drawn while the bot thinks');
    clock.now = const Duration(milliseconds: 1500);
    match.state;
    expect(random.dice, match.revision, reason: 'one die per roll, drawn at the roll');
  });

  test('the human\'s die is drawn at the tap', () {
    final random = CountingRandom(5);
    final match = OfflineMatch(clock, random: random);
    clock.now = const Duration(seconds: 5);
    match.state;
    expect(random.dice, 0);
    expect(match.roll(), isA<Accepted>());
    expect(random.dice, 1);
  });

  test('the human cannot act on a bot\'s turn', () {
    final match = OfflineMatch(clock, random: Random(2), initial: botToRoll());
    expect(match.roll(), isA<Rejected>());
  });

  test('a match left alone carries on exactly as if watched, and ends with the absent human last', () {
    final watchedClock = FakeClock();
    final stepped = OfflineMatch(watchedClock, random: Random(9));
    for (var ms = 0; ms <= 600000; ms += 100) {
      watchedClock.now = Duration(milliseconds: ms);
      stepped.state;
    }
    final asleepClock = FakeClock();
    final asleep = OfflineMatch(asleepClock, random: Random(9));
    asleepClock.now = const Duration(minutes: 10);
    expect(jsonEncode(asleep.state.toJson()), jsonEncode(stepped.state.toJson()));
    expect(asleep.revision, stepped.revision);
    final end = asleep.state;
    expect(end.phase, Phase.ended, reason: 'five missed windows make the human a quitter');
    expect(end.quitOrder, [0]);
    expect(end.places.last, 0);
  });
}
