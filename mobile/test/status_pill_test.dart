import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/local_game.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/status_pill.dart';
import 'package:material_ui/material_ui.dart';

import 'matches.dart';

void main() {
  // The pill alone over the game of [match], where the die always gives 3.
  Future<ProviderContainer> showPill(
    WidgetTester tester,
    LudoMatch match,
  ) async {
    final container = ProviderContainer.test(
      overrides: [
        savedMatchProvider.overrideWith(() => SavedMatch(match)),
        diceProvider.overrideWithValue(() => 3),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: StatusPill()),
      ),
    );
    await tester.pump();
    return container;
  }

  Future<void> close(WidgetTester tester, ProviderContainer container) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  }

  testWidgets('one word at a time, and each turn is told', (tester) async {
    // Red needs a 1 and Green a 6, so a 3 moves nothing.
    final container = await showPill(
      tester,
      matchOf(
        tokens: {
          red: [55, 56, 56, 56],
        },
      ),
    );
    expect(find.text("Red's turn"), findsOneWidget);

    await tester.pump(personRollWait);
    container.read(gameProvider.notifier).roll();
    await tester.pump(Duration(milliseconds: rollTime.$2));
    await tester.pumpAndSettle();
    expect(find.text('No move'), findsOneWidget);
    expect(find.text("Red's turn"), findsNothing);

    await tester.pump(noMovesPause);
    await tester.pumpAndSettle();
    expect(find.text("Green's turn"), findsOneWidget);
    expect(find.text('No move'), findsNothing);
    await close(tester, container);
  });

  testWidgets('a roll that moves nothing is still told after Continue', (
    tester,
  ) async {
    final container = await showPill(tester, matchOf(die: 5));
    expect(find.text('No move'), findsOneWidget);
    await close(tester, container);
  });
}
