// Taps that must not count, taps that come twice, and Back or a hidden app at every step of a turn (rules section 7, UI spec section 7).
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/widgets/color_choice.dart';
import 'package:ludo/core/widgets/die_view.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/turn_phase.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game_over/game_over_screen.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/new_game/new_game_screen.dart';
import 'package:ludo/features/online/match_screen.dart';
import 'package:ludo/features/online/online_screen.dart';
import 'package:ludo/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fake_server.dart';
import 'game_finders.dart';
import 'matches.dart';

// Two taps before the screen could answer the first one, as with a quick or a shaky finger.
Future<void> _twice(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.tap(finder, warnIfMissed: false);
  await tester.pumpAndSettle();
}

// Also the screens that lie under the one on top.
Finder _all(Type screen) => find.byType(screen, skipOffstage: false);
Finder _allText(String text) => find.text(text, skipOffstage: false);

// Red to choose between two tokens.
final _choice = matchOf(
  die: 2,
  tokens: {
    red: [10, 20, -1, -1],
  },
);

void main() {
  test('a tap counts only when this phone is due to make it', () {
    final flags = [false, true];
    for (final phase in TurnPhase.values) {
      for (final isBot in flags) {
        for (final isBotPlaying in flags) {
          for (final isLost in flags) {
            for (final isRollAsked in flags) {
              for (final wait in [null, const Duration(seconds: 1)]) {
                for (final mySeat in [null, red, green]) {
                  final turn = Turn(
                    matchOf(
                      die: 2,
                      bots: {if (isBot) red},
                      tokens: {
                        red: [10, 55, 20, -1],
                      },
                    ),
                    phase,
                    wait: wait,
                    mySeat: mySeat,
                    isBotPlaying: isBotPlaying,
                    isLost: isLost,
                    isRollAsked: isRollAsked,
                  );
                  final isDue =
                      !isBot && !isBotPlaying && !isLost && mySeat != green;
                  expect(
                    turn.canRoll,
                    isDue &&
                        phase == TurnPhase.waitingForRoll &&
                        wait == null &&
                        !isRollAsked,
                  );
                  // Token 1 would pass Home, and token 3 needs a 6.
                  expect(
                    [
                      for (var token = 0; token < 4; token++)
                        turn.canChoose(token),
                    ],
                    [
                      for (var token = 0; token < 4; token++)
                        isDue &&
                            phase == TurnPhase.waitingForToken &&
                            token.isEven,
                    ],
                  );
                }
              }
            }
          }
        }
      }
    }
  });

  Future<void> openHome(
    WidgetTester tester, [
    Map<String, Object>? saved,
  ]) async {
    useStorage(saved ?? savedName);
    await startApp(tester);
  }

  Future<void> openNewGame(WidgetTester tester) async {
    await openHome(tester);
    await tap(tester, find.text('Play Now'));
  }

  // Back closes what the two taps opened, and nothing else is left under it.
  Future<void> expectHomeAfterOneBack(WidgetTester tester) async {
    await back(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
  }

  testWidgets('two taps on Play Now open one New Game', (tester) async {
    await openHome(tester);
    await _twice(tester, find.text('Play Now'));
    expect(_all(NewGameScreen), findsOneWidget);
    await expectHomeAfterOneBack(tester);
  });

  testWidgets('two taps on Settings open one Settings', (tester) async {
    await openHome(tester);
    await _twice(tester, find.byTooltip('Settings'));
    expect(_all(SettingsScreen), findsOneWidget);
    await expectHomeAfterOneBack(tester);
  });

  testWidgets('two buttons at once open one screen', (tester) async {
    await openHome(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.tap(find.text('Play Now'));
    await tester.pumpAndSettle();
    expect(_all(SettingsScreen), findsOneWidget);
    expect(_all(NewGameScreen), findsNothing);
    await expectHomeAfterOneBack(tester);
  });

  testWidgets('two taps on How to play open one sheet', (tester) async {
    await openHome(tester);
    await _twice(tester, find.byTooltip('How to play'));
    expect(_allText('How to play'), findsOneWidget);
  });

  testWidgets('two taps on Play Online open one screen', (tester) async {
    FakeServer().answer('GET /matches/current', 200, {'matchId': null});
    await openHome(tester);
    await _twice(tester, find.text('Play Online'));
    expect(_all(OnlineScreen), findsOneWidget);
    await expectHomeAfterOneBack(tester);
  });

  testWidgets('two taps on Continue open one game', (tester) async {
    await openHome(tester, savedGame(matchOf()));
    await _twice(tester, find.byTooltip('Continue'));
    expect(_all(GameScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two taps on the cross or New game ask once', (tester) async {
    await openHome(tester, savedGame(matchOf()));
    for (final (button, title) in [
      (find.byTooltip('Quit offline game'), 'Quit this game?'),
      (find.text('New game'), 'Start a new game?'),
    ]) {
      await _twice(tester, button);
      expect(_allText(title), findsOneWidget);
      await tap(tester, find.text('Cancel'));
      expect(find.text(title), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    }
  });

  testWidgets('two taps on Cancel close only the question', (tester) async {
    await openHome(tester, savedGame(matchOf()));
    await tap(tester, find.byTooltip('Continue'));
    await tap(tester, find.byTooltip('Back'));
    await _twice(tester, find.text('Cancel'));
    expect(find.byType(GameScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two taps on Quit or Start new answer once', (tester) async {
    await openHome(tester, savedGame(matchOf()));
    await tap(tester, find.byTooltip('Quit offline game'));
    await _twice(tester, find.text('Quit'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(await readSavedMatch(), isNull);
    await tester.pumpWidget(const SizedBox());

    await openHome(tester, savedGame(matchOf()));
    await tap(tester, find.text('New game'));
    await _twice(tester, find.text('Start new'));
    expect(_all(NewGameScreen), findsOneWidget);
    await expectHomeAfterOneBack(tester);
  });

  testWidgets('two taps on a color pick it and stay on New Game', (
    tester,
  ) async {
    await openNewGame(tester);
    await _twice(tester, find.byType(Tappable));
    expect(find.byType(ColorChoice), findsNWidgets(4));
    await _twice(tester, find.widgetWithText(ColorChoice, 'Yellow'));
    expect(find.byType(NewGameScreen), findsOneWidget);
    expect(find.byType(ColorChoice), findsNothing);
  });

  testWidgets('two taps on Start Game open one game', (tester) async {
    await openNewGame(tester);
    await pickYellow(tester);
    await _twice(tester, find.text('Start Game'));
    expect(_all(GameScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a second Back closes the question, and the game stays', (
    tester,
  ) async {
    await openHome(tester, savedGame(matchOf()));
    await tap(tester, find.byTooltip('Continue'));
    await tester.binding.handlePopRoute();
    // One frame, the soonest a phone can send the next one.
    await tester.pump();
    await back(tester);
    expect(_allText('Leave the game?'), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two taps on the back button of a game ask once', (tester) async {
    await openHome(tester, savedGame(matchOf()));
    await tap(tester, find.byTooltip('Continue'));
    await _twice(tester, find.byTooltip('Back'));
    expect(_allText('Leave the game?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two taps on Leave go Home with the game kept', (tester) async {
    await openHome(tester, savedGame(matchOf()));
    await tap(tester, find.byTooltip('Continue'));
    await tap(tester, find.byTooltip('Back'));
    await _twice(tester, find.text('Leave'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(await readSavedMatch(), isNotNull);
  });

  testWidgets('two taps on Play Again start one new game', (tester) async {
    await openHome(tester, savedGame(lastMove));
    await tester.tap(find.byTooltip('Continue'));
    await tester.pumpAndSettle();
    await finishLastMove(tester);
    expect(find.byType(GameOverScreen), findsOneWidget);
    await _twice(tester, find.text('Play Again'));
    expect(_all(GameScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two fingers on two tokens move only the first', (tester) async {
    await openHome(tester, savedGame(_choice));
    await tap(tester, find.byTooltip('Continue'));
    await tester.tap(token(red, 1));
    await tester.tap(token(red, 0));
    await tester.pump();
    expect(shownTurn(tester).token, 1);
    expect(shownTurn(tester).latest.seats[red.index].tokens, [10, 22, -1, -1]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two taps on Create Game or Join ask the server once', (
    tester,
  ) async {
    for (final (request, start) in [
      (
        'POST /matches',
        (WidgetTester tester) async {
          await _twice(tester, find.text('Create Game'));
        },
      ),
      (
        'POST /matches/join',
        (WidgetTester tester) async {
          await tester.enterText(find.byType(TextField), '012345');
          await tester.pump();
          await _twice(tester, find.text('Join'));
        },
      ),
    ]) {
      final server = FakeServer()
        ..answer('GET /matches/current', 200, {'matchId': null});
      useStorage(savedName, signedIn);
      await startApp(tester);
      await tap(tester, find.text('Play Online'));
      await start(tester);
      expect(server.requests.where((made) => made == request), hasLength(1));
      expect(_all(MatchScreen), findsOneWidget);
      await closeApp(tester);
    }
  });

  testWidgets('two Backs in a lobby ask once, and Quit goes once', (
    tester,
  ) async {
    final server = await openOnline(tester, lobby(twoPeople));
    server.answer('DELETE /matches/current', 204);
    await _twice(tester, find.byTooltip('Back'));
    expect(_allText('Quit this game?'), findsOneWidget);
    server.answer('GET /matches/current', 200, {'matchId': null});
    await _twice(tester, find.text('Quit'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(
      server.requests.where((made) => made == 'DELETE /matches/current'),
      hasLength(1),
    );
    await closeApp(tester);
  });

  // Each step of a turn a saved game can be opened in, and how to get there from it.
  final steps = <TurnPhase, (LudoMatch, Future<void> Function(WidgetTester))>{
    TurnPhase.waitingForRoll: (matchOf(), (tester) async {}),
    TurnPhase.rolling: (
      matchOf(),
      (tester) async {
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(panel(red));
      },
    ),
    TurnPhase.checkingMoves: (matchOf(die: 5), (tester) async {}),
    TurnPhase.waitingForToken: (_choice, (tester) async {}),
    TurnPhase.moving: (
      _choice,
      (tester) async {
        await tester.tap(token(red, 0));
      },
    ),
  };

  Future<Turn> openAt(WidgetTester tester, TurnPhase phase) async {
    final (match, reach) = steps[phase] ?? (throw StateError('no $phase'));
    await openHome(tester, savedGame(match));
    await tester.tap(find.byTooltip('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await reach(tester);
    await tester.pump();
    final turn = shownTurn(tester);
    expect(turn.phase, phase);
    return turn;
  }

  testWidgets('Back asks at every step, the game waits, and goes on', (
    tester,
  ) async {
    for (final phase in steps.keys) {
      final before = await openAt(tester, phase);
      await back(tester);
      expect(find.text('Leave the game?'), findsOneWidget, reason: '$phase');
      await tester.pump(const Duration(seconds: 30));
      expect(shownTurn(tester), same(before), reason: '$phase');
      await tap(tester, find.text('Cancel'));
      expect(shownTurn(tester).phase, phase);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a hidden app is saved and waits at every step', (tester) async {
    for (final phase in steps.keys) {
      final before = await openAt(tester, phase);
      await send(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]);
      await tester.pump(const Duration(seconds: 30));
      expect(shownTurn(tester), same(before), reason: '$phase');
      // Before the first roll of this visit there is already a saved game.
      expect(await readSavedMatch(), isNotNull, reason: '$phase');
      await send(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump(const Duration(seconds: 3));
      if (before.wait != null) {
        expect(shownTurn(tester), isNot(same(before)), reason: '$phase');
      } else {
        expect(shownTurn(tester), same(before), reason: '$phase');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a hidden app under a question stays held until both end', (
    tester,
  ) async {
    await openHome(tester, savedGame(matchOf(bots: {red})));
    await tap(tester, find.byTooltip('Continue'));
    await tap(tester, find.byTooltip('Back'));
    final before = shownTurn(tester);
    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump(const Duration(seconds: 5));
    expect(shownTurn(tester), same(before));
    await tap(tester, find.text('Cancel'));
    await tester.pump(const Duration(seconds: 2));
    expect(shownTurn(tester), isNot(same(before)));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'a corner that is not to play, and the board itself, take no tap',
    (tester) async {
      await openHome(tester, savedGame(matchOf()));
      await tap(tester, find.byTooltip('Continue'));
      await tester.pump(const Duration(milliseconds: 500));
      final before = shownTurn(tester);
      for (final color in SeatColor.values.skip(1)) {
        await tester.tap(panel(color));
      }
      for (final color in SeatColor.values) {
        await tester.tap(token(color, 0), warnIfMissed: false);
      }
      await tester.pump();
      expect(shownTurn(tester), same(before));
      expect(find.byType(DieView), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
