// Whole games on this phone, step by step through the turn state machine (docs/LUDO_RULES.md sections 1, 5, 7 and 8), with seeded dice and fake time.
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/turn_phase.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/local_game.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn.dart';

import 'matches.dart';

// How long the spec gives each step that needs no tap, in milliseconds.
(int, int) _specWait(Turn turn) {
  final isBot = turn.match.activeSeat.isBot;
  return switch (turn.phase) {
    TurnPhase.waitingForRoll => isBot ? (800, 1200) : (500, 500),
    TurnPhase.rolling => (700, 900),
    TurnPhase.checkingMoves when turn.outcome == RollOutcome.noMoves => (
      1200,
      1200,
    ),
    TurnPhase.checkingMoves when turn.outcome == RollOutcome.threeSixes => (
      1500,
      1500,
    ),
    TurnPhase.checkingMoves ||
    TurnPhase.waitingForToken => isBot ? (350, 900) : (350, 350),
    TurnPhase.moving => _moveTime(turn),
    TurnPhase.gameOver => (0, 0),
  };
}

// 150 for each square, and leaving the yard is one.
(int, int) _moveTime(Turn turn) {
  final from = turn.match.activeSeat.tokens[turn.token ?? 0];
  final to =
      turn.latest.seats[turn.match.activeSeatIndex].tokens[turn.token ?? 0];
  final time = 150 * (from == -1 ? 1 : to - from);
  return (time, time);
}

void main() {
  for (final (seed, people) in [
    {red},
    {red, yellow},
    {green, yellow, blue},
    SeatColor.values.toSet(),
  ].indexed) {
    testWidgets('a whole game of ${people.length} people ends with 4 places', (
      tester,
    ) async {
      final random = Random(seed);
      var rolls = 0;
      final container = ProviderContainer.test(
        overrides: [
          savedMatchProvider.overrideWith(
            () => SavedMatch(
              matchOf(bots: {...SeatColor.values}.difference(people)),
            ),
          ),
          diceProvider.overrideWithValue(() {
            rolls++;
            return random.nextInt(6) + 1;
          }),
        ],
      )..listen(gameProvider, (_, _) {});
      Turn turn() => container.read(gameProvider);
      final game = container.read(gameProvider.notifier) as LocalGame;
      var thrown = 0;
      final seen = <TurnPhase>{};

      for (var step = 0; turn().phase != TurnPhase.gameOver; step++) {
        expect(step, lessThan(20000));
        final now = turn();
        final isPerson = !now.match.activeSeat.isBot;
        seen.add(now.phase);
        expect(now.match.activeSeat.isFinished, isFalse);
        if (now.wait case final wait?) {
          final (min, max) = _specWait(now);
          expect(
            wait.inMilliseconds,
            inInclusiveRange(min, max),
            reason: '${now.phase} at step $step',
          );
          // No tap counts while a step has its time.
          game
            ..roll()
            ..chooseToken(0)
            ..chooseToken(1)
            ..chooseToken(2)
            ..chooseToken(3);
          expect(turn(), same(now));
          await tester.pump(wait);
          if (turn().phase == TurnPhase.rolling) thrown++;
        } else if (now.canRoll) {
          expect(isPerson, isTrue);
          game.roll();
          thrown++;
        } else {
          expect(now.phase, TurnPhase.waitingForToken);
          expect(isPerson, isTrue);
          final moves = now.match.legalMoves.keys.toList();
          expect(moves.length, greaterThan(1));
          game.chooseToken(moves[random.nextInt(moves.length)]);
        }
        expect(turn(), isNot(same(now)));
      }

      expect(seen, containsAll(TurnPhase.values.take(5)));
      expect(rolls, thrown);
      expect(
        turn().match.seats.map((seat) => seat.rank),
        unorderedEquals([1, 2, 3, 4]),
      );
      // Nothing runs on after the end, or this test would fail.
      container.dispose();
    });
  }

  testWidgets('bots do not move on a fixed beat', (tester) async {
    final container = ProviderContainer.test(
      overrides: [
        savedMatchProvider.overrideWith(
          () => SavedMatch(matchOf(bots: {...SeatColor.values})),
        ),
        diceProvider.overrideWithValue(() => 3),
      ],
    )..listen(gameProvider, (_, _) {});
    final waits = <Duration>{};
    for (var step = 0; step < 60; step++) {
      final now = container.read(gameProvider);
      if (now.wait case final wait?) {
        if (now.phase == TurnPhase.waitingForRoll) waits.add(wait);
        await tester.pump(wait);
      }
    }
    // 20 draws out of 401 times are not all the same.
    expect(waits.length, greaterThan(1));
    container.dispose();
  });
}
