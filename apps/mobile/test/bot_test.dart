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
