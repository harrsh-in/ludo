// Writes docs/engine-cases.json from the rules of the app. Run it after a change of the rules or the step times: `flutter test tool/engine_cases_test.dart`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/secure_rng.dart';
import 'package:ludo/features/new_game/bot_names.dart';

import '../test/engine_cases.dart';
import '../test/matches.dart';
import '../test/spec_board.dart';

// A random game saves the match at every this many steps, and at the last one, to keep the file small.
const savedEvery = 25;

LudoMatch namedMatch({
  Map<SeatColor, List<int>> tokens = const {},
  Map<SeatColor, int> ranks = const {},
  SeatColor turn = red,
}) => matchOf(
  names: Map.fromIterables(SeatColor.values, botNames),
  tokens: tokens,
  ranks: ranks,
  turn: turn,
);

// The case of [start]. [stepAt] gives the die and the token of each step, and null after the last one.
Map<String, Object?> caseOf(
  String name,
  LudoMatch start,
  (int, int)? Function(LudoMatch match, int index) stepAt,
) {
  var match = start;
  final steps = <Map<String, Object?>>[];
  for (
    var next = stepAt(match, 0);
    next != null;
    next = stepAt(match, steps.length)
  ) {
    final (die, token) = next;
    final (step, after) = playStep(match, die, token);
    steps.add(step);
    match = after;
  }
  return {'name': name, 'match': start, 'steps': steps};
}

// A case of given [plays], each a die and a token.
Map<String, Object?> ruleCase(
  String name,
  LudoMatch start,
  List<(int, int)> plays,
) => caseOf(name, start, (_, index) => plays.elementAtOrNull(index));

Map<String, Object?> randomCase(String name) {
  final played = caseOf(name, namedMatch(), (match, _) {
    if (match.isOver) return null;
    final die = SecureGameRng.rollDice();
    final moves = match.roll(die).legalMoves.keys;
    return (die, moves.isEmpty ? 0 : SecureGameRng.pickOne(moves));
  });
  final steps = played['steps']! as List<Map<String, Object?>>;
  for (final (index, step) in steps.indexed) {
    if ((index + 1) % savedEvery != 0 && index != steps.length - 1) {
      step.remove('after');
    }
  }
  return played;
}

// The cases of docs/LUDO_RULES.md section 10. Case 12 is about randomness, so each side tests its own.
List<Map<String, Object?>> ruleCases() => [
  ruleCase(
    '1: 1 to 5 with every token in the yard moves nothing',
    namedMatch(),
    [for (var die = 1; die <= 5; die++) (die, 0)],
  ),
  ruleCase(
    '2: a 6 brings a token onto the start square and rolls again',
    namedMatch(),
    [(6, 0)],
  ),
  for (var die = 2; die <= 6; die++)
    ruleCase(
      '3: Home takes the exact number, $die from 54',
      namedMatch(
        tokens: {
          red: [54, 56, 56, 56],
        },
      ),
      [(die, 0)],
    ),
  ruleCase('4: the third 6 in a row loses the turn', namedMatch(), [
    (6, 0),
    (6, 0),
    (6, 0),
  ]),
  ruleCase(
    '5: a 6 that captures gives one more roll, not two',
    namedMatch(
      tokens: {
        red: [10, -1, -1, -1],
        green: [3, -1, -1, -1],
      },
    ),
    [(6, 0), (2, 0)],
  ),
  // The Green steps and the Red steps that stand on cells 13, 8, 21, 34 and 47.
  for (final (greenSteps, redTarget) in [
    (0, 13),
    (47, 8),
    (8, 21),
    (21, 34),
    (34, 47),
  ])
    ruleCase(
      '6: no capture on the safe square $redTarget steps from Red',
      namedMatch(
        tokens: {
          red: [redTarget - 1, -1, -1, -1],
          green: [greenSteps, -1, -1, -1],
        },
      ),
      [(1, 0)],
    ),
  // The same rules in the numbers of each other color: a cut on an unsafe square, none on a star, and Home by the exact number.
  for (final color in SeatColor.values.skip(1))
    for (final (name, cell, die) in [
      ('a cut', 5, 1),
      ('no cut on a star', 8, 1),
    ])
      ruleCase(
        '${color.label}: $name',
        namedMatch(
          tokens: {
            color: [specStepsAt(color, cell) - die, -1, -1, -1],
            red: [cell, -1, -1, -1],
          },
          turn: color,
        ),
        [(die, 0)],
      ),
  for (final color in SeatColor.values.skip(1))
    ruleCase(
      '${color.label}: the exact number from the home column',
      namedMatch(
        tokens: {
          color: [54, -1, -1, -1],
        },
        turn: color,
      ),
      [(3, 0), (1, 0), (2, 0)],
    ),
  ruleCase(
    '7: a capture sends back every token on the square',
    namedMatch(
      tokens: {
        red: [14, -1, -1, -1],
        green: [3, 3, -1, -1],
      },
    ),
    [(2, 0)],
  ),
  ruleCase(
    '8: tokens of one color share a square',
    namedMatch(
      tokens: {
        red: [10, 8, -1, -1],
      },
    ),
    [(2, 1)],
  ),
  ruleCase(
    '9: two tokens block nobody',
    namedMatch(
      tokens: {
        red: [14, -1, -1, -1],
        green: [3, 3, -1, -1],
      },
    ),
    [(4, 0)],
  ),
  ruleCase(
    '10: a finished seat is skipped',
    namedMatch(
      tokens: {
        green: [56, 56, 56, 56],
      },
      ranks: {green: 1},
    ),
    [(1, 0), (1, 0), (1, 0)],
  ),
  ruleCase(
    '11: the last player gets 4th place and the match is over',
    namedMatch(
      tokens: {
        red: [56, 56, 56, 56],
        green: [56, 56, 56, 56],
        yellow: [56, 56, 56, 55],
      },
      ranks: {red: 1, green: 2},
      turn: yellow,
    ),
    [(1, 3)],
  ),
];

void main() {
  test('writes the shared engine cases', () {
    final cases = {
      'stepTimes': stepTimes,
      'cases': [
        ...ruleCases(),
        for (var game = 1; game <= 3; game++) randomCase('random game $game'),
      ],
    };
    File(engineCasesPath).writeAsStringSync('${jsonEncode(cases)}\n');
  });
}
