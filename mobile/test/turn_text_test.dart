import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/game/turn_text.dart';

import 'matches.dart';

void main() {
  // Every token is in its yard, so only a 6 moves, and not the third one.
  Turn turn(
    TurnPhase phase, {
    int die = 6,
    int sixes = 0,
    bool isBot = false,
  }) => Turn(
    matchOf(die: die, consecutiveSixes: sixes, bots: {if (isBot) red}),
    phase,
  );

  test('the line beside the die tells every step', () {
    for (final (step, prompt) in [
      (turn(TurnPhase.waitingForRoll), 'Red • Tap to roll'),
      (turn(TurnPhase.waitingForRoll, isBot: true), 'Red is rolling...'),
      (turn(TurnPhase.rolling), 'Rolling...'),
      (turn(TurnPhase.rolling, isBot: true), 'Red is rolling...'),
      (turn(TurnPhase.checkingMoves, die: 5), 'No move'),
      (turn(TurnPhase.checkingMoves, sixes: 3), 'Three 6s! Turn lost'),
      (turn(TurnPhase.checkingMoves), 'Moving...'),
      (turn(TurnPhase.moving), 'Moving...'),
      (turn(TurnPhase.waitingForToken), 'Pick a token'),
      (turn(TurnPhase.waitingForToken, isBot: true), 'Red picking...'),
      (turn(TurnPhase.gameOver), 'Game Over'),
    ]) {
      expect(promptOf(step), prompt);
    }
  });

  test('the pill names what just happened', () {
    final rolling = turn(TurnPhase.rolling);
    for (final (now, text) in [
      (turn(TurnPhase.checkingMoves, die: 5), 'No move'),
      (turn(TurnPhase.checkingMoves, sixes: 3), 'Three 6s! Turn lost'),
      (turn(TurnPhase.checkingMoves), null),
    ]) {
      expect(pillOf(rolling, now), text);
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
      pillOf(moving, Turn(capture.move(0), TurnPhase.waitingForRoll)),
      'Cut!',
    );
    expect(
      pillOf(
        Turn(six, TurnPhase.moving),
        Turn(six.move(0), TurnPhase.waitingForRoll),
      ),
      'Roll again!',
    );
    // A turn is told when it passes, and for the first one on screen.
    final next = Turn(passed, TurnPhase.waitingForRoll);
    for (final before in [moving, null]) {
      expect(pillOf(before, next), "Green's turn");
    }
    expect(
      pillOf(turn(TurnPhase.waitingForRoll), turn(TurnPhase.rolling)),
      isNull,
    );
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
