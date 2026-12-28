import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';
import 'matches.dart';

void main() {
  setUp(() => useStorage(savedName));

  testWidgets('fits a phone with no scrolling', (tester) async {
    await startApp(tester);
    expectNoScroll(tester);
  });

  testWidgets('the die is thrown once, as Home opens', (tester) async {
    await startApp(tester, isStill: false);
    DieView die() => tester.widget(find.byType(DieView));
    final (value, rollTime) = (die().value, die().rollTime);
    expect(rollTime, isNotNull);

    await tap(tester, find.text('Play Now'));
    await tap(tester, find.byTooltip('Back'));
    expect((die().value, die().rollTime), (value, rollTime));
  });

  testWidgets('a saved match shows who plays and whose turn it is', (
    tester,
  ) async {
    for (final (bots, text) in [
      ({green, yellow, blue}, '1 Player + 3 Bots • Turn: Green'),
      ({green, yellow}, '2 Players + 2 Bots • Turn: Green'),
      ({yellow}, '3 Players + 1 Bot • Turn: Green'),
      (<SeatColor>{}, '4 Players • Turn: Green'),
    ]) {
      useStorage(savedGame(matchOf(bots: bots, turn: green)));
      await startApp(tester);
      expect(find.text(text), findsOneWidget);
      expectNoScroll(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a match is resumed, or discarded after a question', (
    tester,
  ) async {
    useStorage(savedGame(matchOf()));
    await startApp(tester);
    await tap(tester, find.text('Continue'));
    expect(find.byType(GameScreen), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Save & Exit'));

    await tap(tester, find.byTooltip('Delete game'));
    await tap(tester, find.text('Cancel'));
    expect(find.text('Continue'), findsOneWidget);

    await tap(tester, find.byTooltip('Delete game'));
    await tap(tester, find.text('Delete'));
    expect(find.text('Continue'), findsNothing);
    expect(await readSavedMatch(), isNull);
  });

  testWidgets('a broken save opens Home with nothing to resume', (
    tester,
  ) async {
    for (final Object saved in ['nonsense', '{}', 5]) {
      useStorage({...savedName, 'saved_match': saved});
      await startApp(tester);
      expect(find.text('Play Now'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the name can be changed', (tester) async {
    await startApp(tester);
    await tap(tester, find.text('Harsh'));
    await tester.enterText(find.byType(TextField), 'Asha');
    await tester.pump();
    await tap(tester, find.text('Save name'));

    expect(find.text('Asha'), findsOneWidget);
    expect(await SharedPreferencesAsync().getString('player_name'), 'Asha');
  });

  testWidgets('vibration can be turned off and stays off', (tester) async {
    final vibrations = recordVibrations(tester);
    await startApp(tester);
    await tap(tester, find.byTooltip('Turn vibration off'));
    vibrations.clear();
    await tap(tester, find.byTooltip('How to play'));
    expect(find.text('How to play'), findsOneWidget);
    expect(vibrations, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await startApp(tester);
    await tap(tester, find.byTooltip('Turn vibration on'));
    expect(vibrations, hasLength(1));
  });
}
