import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/app_theme.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/game/match_stand_in.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';
import 'failing_storage.dart';
import 'matches.dart';

void main() {
  // Red to choose between two tokens.
  final choice = matchOf(
    die: 2,
    tokens: {
      red: [10, 20, -1, -1],
    },
  );
  Future<void> resume(WidgetTester tester, LudoMatch match) async {
    useStorage(savedGame(match));
    await startApp(tester);
    await tap(tester, find.text('Resume'));
  }

  Future<List<int>?> savedRedTokens() async {
    final match = await readSavedMatch();
    return match == null ? null : tokensOf(match, red);
  }

  // The step on screen. It is the same object until the match goes on.
  Turn shown(WidgetTester tester) =>
      tester.widget<MatchStandIn>(find.byType(MatchStandIn)).turn;
  bool canRoll(WidgetTester tester) => tester
      .widget<FilledButton>(find.widgetWithText(FilledButton, 'Roll'))
      .enabled;
  Future<void> send(WidgetTester tester, List<AppLifecycleState> states) async {
    states.forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
  }

  testWidgets('a move is saved as it starts', (tester) async {
    await resume(tester, choice);
    expect(canRoll(tester), isFalse);
    await tester.tap(find.text('Move token 1 (Square 11)'));
    await tester.pump();

    expect(find.text('Moving...'), findsOneWidget);
    expect(await savedRedTokens(), [12, 20, -1, -1]);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Turn: Green'), findsOneWidget);
    expect(canRoll(tester), isTrue);
  });

  testWidgets('a roll is saved as it starts', (tester) async {
    await resume(tester, matchOf());
    await tester.tap(find.text('Roll'));
    await tester.pump();
    expect(find.text('Rolling...'), findsOneWidget);
    expect(canRoll(tester), isFalse);
    // With every token in the yard, only a 6 keeps the turn.
    final saved = await readSavedMatch();
    expect(saved?.die, anyOf(isNull, 6));
    expect(saved?.activeSeat.color, saved?.die == null ? green : red);
  });

  testWidgets('a match in the background is saved and waits', (tester) async {
    await resume(tester, matchOf(bots: {red}));
    await SharedPreferencesAsync().remove('saved_match');

    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
    expect(await savedRedTokens(), isNotNull);
    final before = shown(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(shown(tester), same(before));

    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(shown(tester), isNot(same(before)));
  });

  testWidgets('back asks, and Save & Exit leaves no bot running', (
    tester,
  ) async {
    await resume(tester, matchOf(bots: {red}));
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Leave the match?'), findsOneWidget);
    // Bots wait for the answer.
    final before = shown(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(shown(tester), same(before));
    await tap(tester, find.text('Cancel'));
    expect(find.byType(GameScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(shown(tester), isNot(same(before)));

    // The back button of the phone asks too.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Save & Exit'));
    expect(find.byType(HomeScreen), findsOneWidget);
    final saved = await SharedPreferencesAsync().getString('saved_match');
    await tester.pump(const Duration(seconds: 5));
    expect(await SharedPreferencesAsync().getString('saved_match'), saved);
    expect(saved, isNotNull);
    // A timer left running would fail the test here.
  });

  testWidgets('a finished match is not kept and closes with no question', (
    tester,
  ) async {
    const home = [56, 56, 56, 56];
    await resume(
      tester,
      matchOf(
        die: 1,
        tokens: {
          red: [55, 56, 56, 56],
          green: home,
          yellow: home,
        },
        ranks: {green: 1, yellow: 2},
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.text('Game Over'), findsOneWidget);
    expect(await readSavedMatch(), isNull);

    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
  });

  testWidgets('a save that fails says so and play goes on', (tester) async {
    await resume(tester, choice);
    useFailingStorage();
    await tester.tap(find.text('Move token 2 (Square 21)'));
    await tester.pumpAndSettle();
    expect(find.text(saveFailedMessage), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Turn: Green'), findsOneWidget);
  });

  testWidgets('every step of a turn is told in words', (tester) async {
    final bot = matchOf(bots: {red}, die: 6);
    for (final (turn, prompt) in [
      (Turn(bot, TurnPhase.waitingForRoll), 'Red rolling...'),
      (Turn(bot, TurnPhase.waitingForToken), 'Red choosing...'),
      (
        Turn(bot, TurnPhase.checkingMoves, outcome: RollOutcome.noMoves),
        'No legal moves',
      ),
      (
        Turn(bot, TurnPhase.checkingMoves, outcome: RollOutcome.threeSixes),
        'Three 6s — turn forfeited!',
      ),
      (
        Turn(bot, TurnPhase.checkingMoves, outcome: RollOutcome.canMove),
        'Moving...',
      ),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: appTheme(Brightness.light),
            home: Scaffold(
              body: SingleChildScrollView(child: MatchStandIn(turn)),
            ),
          ),
        ),
      );
      expect(find.text(prompt), findsOneWidget);
    }
    // Places a token can be in.
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: appTheme(Brightness.light),
          home: Scaffold(
            body: SingleChildScrollView(
              child: MatchStandIn(
                Turn(
                  matchOf(
                    tokens: {
                      red: [-1, 0, 53, 56],
                      green: [56, 56, 56, 56],
                    },
                    ranks: {green: 1},
                  ),
                  TurnPhase.waitingForRoll,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Yard, Square 1, Column 3, Home'), findsOneWidget);
    expect(find.text('Green, place 1'), findsOneWidget);
  });
}
