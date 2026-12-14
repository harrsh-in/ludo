import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/rules/engine.dart';

// G4: the shared fixtures in packages/rules are the contract both engines must pass. `flutter test` runs from apps/mobile.
const rulesDir = '../../packages/rules';

Map<String, dynamic> readJson(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final rules = readJson('$rulesDir/rules.json');
  final fixturePaths = [
    ...Directory('$rulesDir/fixtures').listSync().map((entry) => entry.path),
    '$rulesDir/test/examples/GR1-six-enters.json',
  ].where((path) => path.endsWith('.json')).toList()..sort();

  test('matches the rules version and board geometry', () {
    expect(rulesVersion, rules['rulesVersion']);
    final board = rules['board'] as Map<String, dynamic>;
    expect(Board.seats, (board['colours'] as List).length);
    expect({
      'tokensPerSeat': Board.tokensPerSeat,
      'trackLength': Board.trackLength,
      'startSquares': Board.startSquares,
      'starSquares': Board.starSquares,
      'lastTrackStep': Board.lastTrackStep,
      'homeColumnLength': Board.homeColumnLength,
      'yard': Board.yard,
      'home': Board.home,
    }, Map.of(board)..remove('colours'));
  });

  test('finds fixtures', () {
    expect(fixturePaths.length, greaterThan(1));
  });

  for (final path in fixturePaths) {
    final fixture = readJson(path);
    group(path.substring(rulesDir.length + 1), () {
      test('uses the engine rules version', () {
        expect(fixture['rulesVersion'], rulesVersion);
      });

      test('passes every step', () {
        var state = GameState.fromJson(fixture['state'] as Map<String, dynamic>);
        final steps = (fixture['steps'] as List).cast<Map<String, dynamic>>();
        for (var index = 0; index < steps.length; index++) {
          final step = steps[index];
          final expected = step['expect'] as Map<String, dynamic>;
          final label = 'step ${index + 1}: ${jsonEncode(step['command'])}';
          final before = state.toJson();
          final result = apply(state, Command.fromJson(step['command'] as Map<String, dynamic>));
          expect(state.toJson(), before, reason: '$label mutated its input');
          if (expected.containsKey('reject')) {
            expect(result, isA<Rejected>(), reason: label);
            expect((result as Rejected).reason.code, expected['reject'], reason: label);
            continue;
          }
          expect(result, isA<Accepted>(), reason: label);
          state = (result as Accepted).state;
          expect(state.toJson(), expected['state'], reason: label);
          expect([for (final action in legalActions(state)) action.toJson()], expected['legal'], reason: label);
        }
      });
    });
  }
}
