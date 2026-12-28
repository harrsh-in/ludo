import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/game/turn_text.dart';

import 'matches.dart';

void main() {
  final person = matchOf(die: 6);
  final bot = matchOf(bots: {red}, die: 6);
  Turn turn(TurnPhase phase, {RollOutcome? outcome, bool isBot = false}) =>
      Turn(isBot ? bot : person, phase, outcome: outcome);

  test('the line beside the die tells every step', () {
    for (final (step, prompt) in [
      (turn(TurnPhase.waitingForRoll), 'Red • Tap to roll'),
      (turn(TurnPhase.waitingForRoll, isBot: true), 'Red is rolling...'),
      (turn(TurnPhase.rolling), 'Rolling...'),
      (turn(TurnPhase.rolling, isBot: true), 'Red is rolling...'),
      (turn(TurnPhase.checkingMoves, outcome: RollOutcome.noMoves), 'No move'),
      (
        turn(TurnPhase.checkingMoves, outcome: RollOutcome.threeSixes),
        'Three 6s! Turn lost',
      ),
      (
        turn(TurnPhase.checkingMoves, outcome: RollOutcome.canMove),
        'Moving...',
      ),
      (turn(TurnPhase.moving), 'Moving...'),
      (turn(TurnPhase.waitingForToken), 'Pick a token'),
      (turn(TurnPhase.waitingForToken, isBot: true), 'Red picking...'),
      (turn(TurnPhase.gameOver), 'Game Over'),
    ]) {
      expect(promptOf(step), prompt);
    }
  });

  test('the pill names what just happened', () {
    String? said(Turn before, Turn now) => pillOf(before, now)?.text;
    final rolling = turn(TurnPhase.rolling);
    for (final (outcome, text) in [
      (RollOutcome.noMoves, 'No move'),
      (RollOutcome.threeSixes, 'Three 6s! Turn lost'),
      (RollOutcome.canMove, null),
    ]) {
      expect(
        said(rolling, turn(TurnPhase.checkingMoves, outcome: outcome)),
        text,
      );
    }

    final capture = matchOf(
      die: 2,
      tokens: {
        red: [14, -1, -1, -1],
        green: [3, -1, -1, -1],
      },
    );
    final six = matchOf(die: 6);
    final passed = matchOf(turn: green);
    final moving = Turn(capture, TurnPhase.moving);
    // A capture also gives a roll, and is the bigger news.
    expect(
      said(moving, Turn(capture.move(0), TurnPhase.waitingForRoll)),
      'Cut!',
    );
    expect(
      said(
        Turn(six, TurnPhase.moving),
        Turn(six.move(0), TurnPhase.waitingForRoll),
      ),
      'Roll again!',
    );
    expect(said(moving, Turn(passed, TurnPhase.waitingForRoll)), isNull);

    final note = pillOf(
      moving,
      Turn(matchOf(bots: {green}, turn: green), TurnPhase.waitingForRoll),
    );
    expect(note, (text: 'Green is rolling...', isQuiet: true));
  });

  test('a token is placed in words', () {
    expect([-1, 0, 50, 53, 56].map(placeName), [
      'Not out',
      'Square 1',
      'Square 51',
      'Home path 3',
      'Home',
    ]);
  });
}
