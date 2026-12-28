import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/local_game.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';

import 'matches.dart';

void main() {
  late ProviderContainer container;
  Turn turn() => container.read(gameProvider);
  LocalGame game() => container.read(gameProvider.notifier) as LocalGame;
  Duration ms(int count) => Duration(milliseconds: count);
  Matcher between(int min, int max) =>
      allOf(greaterThanOrEqualTo(ms(min)), lessThanOrEqualTo(ms(max)));

  // Opens the game of [match], where the die gives [rolls] in turn.
  void open(LudoMatch? match, [List<int> rolls = const []]) {
    final die = rolls.iterator;
    container = ProviderContainer.test(
      overrides: [
        savedMatchProvider.overrideWith(() => SavedMatch(match)),
        diceProvider.overrideWithValue(() => (die..moveNext()).current),
      ],
    )..listen(gameProvider, (_, _) {});
  }

  // Lets the step under way finish.
  Future<void> finishStep(WidgetTester tester) async {
    final wait = turn().wait;
    expect(wait, isNotNull, reason: '${turn().phase} waits for a tap');
    await tester.pump(wait);
  }

  testWidgets('a roll with no move passes the turn after a pause', (
    tester,
  ) async {
    open(matchOf(), [3]);
    // A tap before the word on screen has had its time does nothing.
    game().roll();
    expect(turn().phase, TurnPhase.waitingForRoll);
    expect(turn().canRoll, isFalse);
    expect(turn().wait, ms(500));

    await finishStep(tester);
    expect(turn().canRoll, isTrue);
    expect(turn().wait, isNull);
    game().roll();
    expect(turn().phase, TurnPhase.rolling);
    expect(turn().die, 3);
    expect(turn().wait, between(700, 900));
    // The result is decided, but not shown yet.
    expect(turn().match.activeSeat.color, red);
    expect(turn().latest.die, 3);

    await finishStep(tester);
    expect(turn().phase, TurnPhase.checkingMoves);
    expect(turn().outcome, RollOutcome.noMoves);
    expect(turn().wait, ms(1200));

    await finishStep(tester);
    expect(turn().phase, TurnPhase.waitingForRoll);
    expect(turn().match.activeSeat.color, green);
    expect(turn().die, 3);
    container.dispose();
  });

  testWidgets('the third 6 in a row is shown and passes the turn', (
    tester,
  ) async {
    open(matchOf(consecutiveSixes: 2), [6]);
    await finishStep(tester);
    game().roll();
    await finishStep(tester);
    expect(turn().outcome, RollOutcome.threeSixes);
    expect(turn().wait, ms(1500));

    await finishStep(tester);
    expect(turn().match.activeSeat.color, green);
    container.dispose();
  });

  testWidgets('a single move of a person is made for them', (tester) async {
    open(
      matchOf(
        tokens: {
          red: [10, -1, -1, -1],
        },
      ),
      [2],
    );
    await finishStep(tester);
    game().roll();
    await finishStep(tester);
    expect(turn().phase, TurnPhase.checkingMoves);
    expect(turn().wait, ms(350));

    await finishStep(tester);
    expect(turn().phase, TurnPhase.moving);
    expect(turn().token, 0);
    // Two squares.
    expect(turn().wait, ms(300));
    expect(tokensOf(turn().match, red).first, 10);
    expect(tokensOf(turn().latest, red).first, 12);

    await finishStep(tester);
    expect(turn().phase, TurnPhase.waitingForRoll);
    expect(tokensOf(turn().match, red).first, 12);
    expect(turn().match.activeSeat.color, green);
    container.dispose();
  });

  testWidgets('only a tap that fits the turn counts', (tester) async {
    open(
      matchOf(
        tokens: {
          red: [10, 20, -1, -1],
        },
      ),
      [2],
    );
    await finishStep(tester);
    game().chooseToken(0);
    expect(turn().phase, TurnPhase.waitingForRoll);

    // The second tap would ask for a second roll, and there is none.
    game()
      ..roll()
      ..roll();
    game().chooseToken(0);
    expect(turn().phase, TurnPhase.rolling);

    await finishStep(tester);
    expect(turn().phase, TurnPhase.waitingForToken);
    expect(turn().wait, isNull);
    game()
      ..roll()
      ..chooseToken(2);
    expect(turn().phase, TurnPhase.waitingForToken);

    game()
      ..chooseToken(1)
      ..chooseToken(0)
      ..roll();
    expect(turn().token, 1);
    await finishStep(tester);
    expect(tokensOf(turn().match, red), [10, 22, -1, -1]);
    container.dispose();
  });

  testWidgets('a bot plays by itself, with a new wait each time', (
    tester,
  ) async {
    open(matchOf(bots: {red}), [6]);
    expect(turn().wait, between(800, 1200));
    game()
      ..roll()
      ..chooseToken(0);
    expect(turn().phase, TurnPhase.waitingForRoll);

    await finishStep(tester);
    expect(turn().phase, TurnPhase.rolling);
    await finishStep(tester);
    // Four tokens can leave the yard.
    expect(turn().phase, TurnPhase.waitingForToken);
    expect(turn().wait, between(350, 900));
    game().chooseToken(0);
    expect(turn().phase, TurnPhase.waitingForToken);

    await finishStep(tester);
    expect(turn().phase, TurnPhase.moving);
    // Leaving the yard is one step.
    expect(turn().wait, ms(150));
    await finishStep(tester);
    // A 6 gives one more roll.
    expect(turn().phase, TurnPhase.waitingForRoll);
    expect(turn().match.activeSeat.color, red);
    container.dispose();
  });

  testWidgets('a bot waits before its only move too', (tester) async {
    open(
      matchOf(
        bots: {red},
        tokens: {
          red: [10, -1, -1, -1],
        },
      ),
      [2],
    );
    await finishStep(tester);
    await finishStep(tester);
    expect(turn().phase, TurnPhase.checkingMoves);
    expect(turn().wait, between(350, 900));
    await finishStep(tester);
    expect(turn().phase, TurnPhase.moving);
    container.dispose();
  });

  testWidgets('nothing moves until every hold is released', (tester) async {
    open(matchOf(bots: {red}), [3]);
    game()
      ..hold()
      ..hold();
    await tester.pump(ms(5000));
    game().release();
    await tester.pump(ms(5000));
    expect(turn().phase, TurnPhase.waitingForRoll);

    game().release();
    await finishStep(tester);
    expect(turn().phase, TurnPhase.rolling);
    // A closed game leaves no timer behind, or this test would fail.
    container.dispose();
  });

  testWidgets('a saved roll is played, not rolled again', (tester) async {
    open(matchOf(die: 6));
    expect(turn().phase, TurnPhase.waitingForToken);
    expect(turn().die, 6);

    open(
      matchOf(
        die: 2,
        tokens: {
          red: [10, -1, -1, -1],
        },
      ),
    );
    expect(turn().phase, TurnPhase.checkingMoves);
    await finishStep(tester);
    await finishStep(tester);
    expect(tokensOf(turn().match, red).first, 12);
    container.dispose();
  });

  testWidgets('a saved roll that moves nothing is shown, then passes', (
    tester,
  ) async {
    for (final (match, outcome, pause) in [
      (matchOf(die: 5), RollOutcome.noMoves, 1200),
      (matchOf(die: 6, consecutiveSixes: 3), RollOutcome.threeSixes, 1500),
    ]) {
      open(match);
      expect(turn().phase, TurnPhase.checkingMoves);
      expect(turn().outcome, outcome);
      expect(turn().wait, ms(pause));

      await finishStep(tester);
      expect(turn().match.activeSeat.color, green);
      container.dispose();
    }
  });

  testWidgets('the last token Home ends the match', (tester) async {
    const home = [56, 56, 56, 56];
    open(
      matchOf(
        tokens: {
          red: [55, 56, 56, 56],
          green: home,
          yellow: home,
        },
        ranks: {green: 1, yellow: 2},
      ),
      [1],
    );
    await finishStep(tester);
    game().roll();
    await finishStep(tester);
    await finishStep(tester);
    await finishStep(tester);
    expect(turn().phase, TurnPhase.gameOver);
    expect(turn().wait, isNull);
    game().roll();
    expect(turn().phase, TurnPhase.gameOver);
  });

  test('there is no game without a match', () {
    container = ProviderContainer.test(
      overrides: [savedMatchProvider.overrideWith(SavedMatch.new)],
    );
    expect(turn, throwsA(anything));
  });
}
