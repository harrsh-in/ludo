import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/rules/bot.dart';
import 'package:ludo/rules/engine.dart';

// G3: bots choose from the current die and public board only. Shared bot fixtures replay recorded dice. `flutter test` runs from apps/mobile.
const botsDir = '../../packages/rules/bots';

GameState rolled(GameState state, int die) => switch (apply(state, RollCommand(state.turn, die))) {
  Accepted(:final state) => state,
  Rejected(:final reason) => throw StateError('roll rejected: ${reason.code}'),
};

void main() {
  pauseTests();

  final fixtures = {
    for (final entry in Directory(botsDir).listSync().where((entry) => entry.path.endsWith('.json')))
      entry.uri.pathSegments.last.replaceAll('.json', ''): jsonDecode(File(entry.path).readAsStringSync()) as Map<String, dynamic>,
  };
  GameState initial(String id) => GameState.fromJson(fixtures[id]!['state'] as Map<String, dynamic>);

  test('finds fixtures', () {
    expect(fixtures, isNotEmpty);
  });

  for (final MapEntry(key: id, value: fixture) in fixtures.entries) {
    test('$id replays the recorded dice', () {
      expect(fixture['rulesVersion'], rulesVersion);
      var state = initial(id);
      final steps = (fixture['steps'] as List).cast<Map<String, dynamic>>();
      for (var index = 0; index < steps.length; index++) {
        final step = steps[index];
        final label = 'step ${index + 1}: die ${step['die']}';
        state = rolled(state, step['die'] as int);
        final choices = botChoices(state);
        expect(choices.best, step['best'], reason: label);
        expect(choices.good, step['good'], reason: label);
        if (choices.best.isEmpty) continue;
        final moved = apply(state, MoveCommand(state.turn, choices.best.first));
        expect(moved, isA<Accepted>(), reason: label);
        state = (moved as Accepted).state;
      }
    });
  }

  group('chooseBotToken', () {
    late GameState state;
    setUp(() => state = rolled(initial('G3-recorded-dice'), 6));

    test('usually plays a best move', () {
      expect(chooseBotToken(state, () => 0.5), 0);
    });

    test('sometimes plays another reasonable move', () {
      final draws = [0.1, 0.99];
      expect(chooseBotToken(state, () => draws.removeAt(0)), 3);
    });

    test('picks at random between equally good moves', () {
      final tied = rolled(initial('G3-furthest-token'), 2);
      expect(chooseBotToken(tied, () => 0.5), 1);
      expect(chooseBotToken(tied, () => 0.2), 0);
    });

    test('returns null outside a move phase', () {
      expect(chooseBotToken(initial('G3-recorded-dice')), isNull);
    });
  });
}

GameState pauseState(List<int> red, {Phase phase = Phase.move, int die = 6, List<int> green = const [-1, -1, -1, -1]}) => GameState(
  turn: 0,
  phase: phase,
  die: die,
  sixes: 0,
  seats: [
    Seat(kind: SeatKind.bot, status: SeatStatus.playing, missed: 0, tokens: red),
    Seat(kind: SeatKind.bot, status: SeatStatus.playing, missed: 0, tokens: green),
    for (var seat = 2; seat < Board.seats; seat++)
      Seat(kind: SeatKind.bot, status: SeatStatus.playing, missed: 0, tokens: const [-1, -1, -1, -1]),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

void pauseTests() {
  Duration shortest(GameState state) => thinkingPause(state, () => 0);
  Duration longest(GameState state) => thinkingPause(state, () => 0.999999);

  test('thinking pause before a roll is 0.7–1.5 s', () {
    final state = pauseState(const [-1, -1, -1, -1], phase: Phase.roll, die: 0);
    expect(shortest(state), const Duration(milliseconds: 700));
    expect(longest(state), const Duration(milliseconds: 1500));
  });

  test('one possible move is quick, even with several tokens in the yard', () {
    final state = pauseState(const [-1, -1, -1, -1]);
    expect(shortest(state), const Duration(milliseconds: 500));
    expect(longest(state), const Duration(milliseconds: 900));
  });

  test('a clearly best move takes a moment', () {
    // A six: leaving the yard onto the safe start square is far ahead of a plain step.
    final state = pauseState(const [10, -1, -1, -1]);
    expect(shortest(state), const Duration(milliseconds: 900));
    expect(longest(state), const Duration(milliseconds: 1600));
  });

  test('a close choice takes longest, always far inside the window', () {
    // A 3 with two tokens out on plain squares and nothing near: either move is reasonable.
    final state = pauseState(const [10, 20, -1, -1], die: 3);
    expect(shortest(state), const Duration(milliseconds: 1600));
    expect(longest(state), const Duration(milliseconds: 3000));
  });
}
