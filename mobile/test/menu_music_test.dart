import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'matches.dart';

void main() {
  // Red needs a 1 to finish third, which ends the match.
  final last = matchOf(
    die: 1,
    tokens: {
      red: [55, 56, 56, 56],
      green: [56, 56, 56, 56],
      yellow: [56, 56, 56, 56],
    },
    ranks: {green: 1, yellow: 2},
  );

  Future<void> leaveGame(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Leave'));
  }

  testWidgets('plays on the name screen', (tester) async {
    useStorage();
    await startApp(tester);
    expect(isMusicOn, isTrue);
  });

  testWidgets('plays until the first roll of a new game', (tester) async {
    useStorage(savedName);
    await startApp(tester);
    expect(isMusicOn, isTrue);
    await tap(tester, find.text('Play Now'));
    expect(isMusicOn, isTrue);
    // The only color to pick is the player's, as the bots take theirs.
    await tap(tester, find.byType(Tappable));
    await tap(tester, find.text('Yellow'));
    await tap(tester, find.text('Start Game'));
    expect(isMusicOn, isTrue);
    // Who starts is random: a person taps the die, a bot rolls by itself.
    await tester.pump(personRollWait);
    await tap(tester, find.byType(DieView));
    await tester.pump(const Duration(seconds: 2));
    expect(isMusicOn, isFalse);
    await leaveGame(tester);
    expect(isMusicOn, isTrue);
  });

  testWidgets('is silent in Settings, and with sound off', (tester) async {
    useStorage(savedName);
    await startApp(tester);
    await tap(tester, find.byTooltip('Settings'));
    expect(isMusicOn, isFalse);
    await tap(tester, find.byTooltip('Back'));
    expect(isMusicOn, isTrue);
    await tap(tester, find.byTooltip('Settings'));
    await tap(tester, find.text('Sound'));
    await tap(tester, find.byTooltip('Back'));
    expect(isMusicOn, isFalse);
  });

  testWidgets('stops while the app is out of sight', (tester) async {
    useStorage(savedName);
    await startApp(tester);
    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
    expect(isMusicOn, isFalse);
    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect(isMusicOn, isTrue);
  });

  testWidgets('plays on Continue until the next roll', (tester) async {
    useStorage(savedGame(matchOf()));
    await startApp(tester);
    await tap(tester, find.byTooltip('Continue'));
    expect(isMusicOn, isTrue);
    await tester.pump(personRollWait);
    await tap(tester, find.byType(DieView));
    expect(isMusicOn, isFalse);
    await leaveGame(tester);
  });

  testWidgets('is silent on Game Over and plays again with Play Again', (
    tester,
  ) async {
    useStorage(savedGame(last));
    await startApp(tester);
    await tap(tester, find.byTooltip('Continue'));
    // The saved roll moves by itself and ends the match.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(isMusicOn, isFalse);
    await tap(tester, find.text('Play Again'));
    expect(isMusicOn, isTrue);
  });
}
