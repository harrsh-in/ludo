import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:material_ui/material_ui.dart';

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
    expect(die().angled, isTrue);

    await tap(tester, find.text('Play Now'));
    await tap(tester, find.byTooltip('Back'));
    expect((die().value, die().rollTime), (value, rollTime));
  });

  testWidgets('a saved match shows whose turn it is', (tester) async {
    useStorage(savedGame(matchOf(names: {green: 'Rohan'}, turn: green)));
    await startApp(tester);
    expect(find.text('Turn: Rohan'), findsOneWidget);
    expectNoScroll(tester);
  });

  testWidgets('a match is resumed, or quit after a question', (tester) async {
    useStorage(savedGame(matchOf()));
    await startApp(tester);
    await tap(tester, find.byTooltip('Continue'));
    expect(find.byType(GameScreen), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Leave'));

    await tap(tester, find.byTooltip('Quit offline game'));
    expect(find.text('It will be deleted.'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(find.byTooltip('Continue'), findsOneWidget);

    await tap(tester, find.byTooltip('Quit offline game'));
    await tap(tester, find.text('Quit'));
    expect(find.byTooltip('Continue'), findsNothing);
    expect(await readSavedMatch(), isNull);
  });

  testWidgets('a finished game is not resumed', (tester) async {
    const home = [56, 56, 56, 56];
    useStorage(
      savedGame(
        matchOf(
          tokens: {red: home, green: home, yellow: home},
          ranks: {green: 1, yellow: 2, red: 3, blue: 4},
        ),
      ),
    );
    await startApp(tester);
    expect(find.byTooltip('Continue'), findsNothing);
  });

  testWidgets('a broken save opens Home with nothing to resume', (
    tester,
  ) async {
    for (final Object saved in ['nonsense', '{}', 5]) {
      useStorage({...savedName, 'saved_match': saved});
      await startApp(tester);
      expect(find.text('Play Now'), findsOneWidget);
      expect(find.byTooltip('Continue'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
