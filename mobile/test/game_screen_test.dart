import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/board_places.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/widgets/banner_ad_slot.dart';
import 'package:ludo/core/widgets/bot_icon.dart';
import 'package:ludo/core/widgets/die_view.dart';
import 'package:ludo/core/widgets/rank_badge.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/turn_phase.dart';
import 'package:ludo/features/game/game_board.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/game/pulse_rings.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game_over/game_over_screen.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';
import 'failing_storage.dart';
import 'game_finders.dart';
import 'matches.dart';

void main() {
  // Red to choose between two tokens.
  final choice = matchOf(
    die: 2,
    tokens: {
      red: [10, 20, -1, -1],
    },
  );
  // Red has one token left in play, which moves by itself and cuts Green.
  final capture = matchOf(
    die: 2,
    tokens: {
      red: [14, 56, 56, 56],
      green: [3, -1, -1, -1],
    },
  );
  // A bot that never has to choose.
  final lone = matchOf(
    bots: {red},
    tokens: {
      red: [10, 56, 56, 56],
    },
  );
  const home = [56, 56, 56, 56];

  Future<void> wait(WidgetTester tester, int milliseconds) =>
      tester.pump(Duration(milliseconds: milliseconds));

  // Stops short of the first step that needs no tap, at 350 ms.
  Future<void> resume(
    WidgetTester tester,
    LudoMatch match, {
    Size screen = const Size(360, 640),
    bool isStill = true,
  }) async {
    useStorage(savedGame(match));
    await startApp(tester, screen: screen, isStill: isStill);
    await tester.ensureVisible(find.byTooltip('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Continue'));
    await tester.pump();
    await wait(tester, 300);
    await tester.pump();
  }

  Future<List<int>?> savedRedTokens() async {
    final match = await readSavedMatch();
    return match == null ? null : tokensOf(match, red);
  }

  Finder dieIn(SeatColor color) =>
      find.descendant(of: panel(color), matching: find.byType(DieView));

  testWidgets('all of it fits every phone, with a full width framed board', (
    tester,
  ) async {
    final full = LudoMatch(
      seats: [
        for (final color in SeatColor.values)
          Seat(
            color: color,
            name: 'Wwwwwwwwwwwwww',
            isBot: color == green,
            // Four tokens on one square, and a finished player.
            tokens: switch (color) {
              SeatColor.red => const [5, 5, 5, 5],
              SeatColor.green => home,
              _ => Seat.inYard,
            },
            rank: color == green ? 1 : null,
          ),
      ],
      activeSeatIndex: red.index,
    );
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final (screen, textScale) in const [
      (Size(320, 480), 1.0),
      (Size(320, 568), 2.0),
      (Size(360, 640), 1.0),
      (Size(420, 933), 2.0),
    ]) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      // An overflow would fail the test.
      await resume(tester, full, screen: screen);
      final board = tester.getRect(find.byType(GameBoard));
      expect(board.width, closeTo(board.height, 0.001));
      // Only a very short phone gets a board narrower than itself.
      if (screen.height > 480) {
        expect(board.width, screen.width - 2 * boardFrameWidth);
      }
      final corner = tester.getRect(panel(blue));
      expect(board.bottom, lessThanOrEqualTo(corner.top));
      expect(
        tester.getRect(find.byType(BannerAdSlot)).top - corner.bottom,
        greaterThanOrEqualTo(12),
      );
      expect(find.text('Wwwwwwwwwwwwww'), findsNWidgets(4));
      expect(find.text('Turn: Wwwwwwwwwwwwww'), findsOneWidget);
      expect(find.byType(RankBadge), findsOneWidget);
      expect(find.byType(BotIcon), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('only the corner of the seat to play has the die', (
    tester,
  ) async {
    await resume(tester, matchOf(turn: yellow));
    expect(find.byType(DieView), findsOneWidget);
    expect(dieIn(yellow), findsOneWidget);
    expect(tester.widget<DieView>(find.byType(DieView)).angled, isFalse);
    // The arrow waits for the word on screen to be read.
    expect(arrows(), findsNothing);
    await tester.pump(personRollWait);
    expect(arrows(), findsOneWidget);
    expect(find.bySemanticsLabel('Yellow • Tap to roll'), findsOneWidget);
    final before = shownTurn(tester);
    await tester.tap(panel(red));
    await tester.pump();
    expect(shownTurn(tester), same(before));
  });

  testWidgets('a tap on the die rolls once', (tester) async {
    await resume(tester, matchOf(), isStill: false);
    await tester.pump(personRollWait);
    await tester.tap(panel(red));
    await tester.pump();
    final rolling = shownTurn(tester);
    expect(rolling.phase, TurnPhase.rolling);
    expect(arrows(), findsNothing);
    await tester.tap(panel(red));
    await wait(tester, 500);
    expect(shownTurn(tester), same(rolling));
    // The roll is saved as it starts, and the turn is still Red's.
    final saved = await readSavedMatch();
    expect(saved?.die, isNotNull);
    expect(saved?.activeSeat.color, red);
    await wait(tester, 1300);
    expect(shownTurn(tester).phase, isNot(TurnPhase.rolling));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('only a tap on a legal token moves it', (tester) async {
    final vibrations = recordVibrations(tester);
    await resume(tester, choice);
    expect(find.byType(PulseRings), findsOneWidget);
    expect(find.bySemanticsLabel('Pick a token'), findsOneWidget);
    vibrations.clear();
    final before = shownTurn(tester);
    // The die is locked, and neither a yard token nor another color can move.
    await tester.tap(panel(red));
    await tester.tap(token(red, 2), warnIfMissed: false);
    await tester.tap(token(green, 0), warnIfMissed: false);
    await wait(tester, 100);
    expect(shownTurn(tester), same(before));
    expect(vibrations, isEmpty);

    final start = tester.getCenter(token(red, 0));
    await tester.tap(token(red, 0));
    await tester.pump();
    expect(vibrations, hasLength(1));
    expect(shownTurn(tester).phase, TurnPhase.moving);
    expect(await savedRedTokens(), [12, 20, -1, -1]);
    // A second tap during the move changes nothing.
    final moving = shownTurn(tester);
    await tester.tap(token(red, 1), warnIfMissed: false);
    await wait(tester, 100);
    expect(shownTurn(tester), same(moving));
    expect(tester.getCenter(token(red, 0)), isNot(start));

    await wait(tester, 200);
    expect(find.text('Turn: Green'), findsOneWidget);
    expect(dieIn(green), findsOneWidget);
    expect(find.byType(PulseRings), findsNothing);
  });

  testWidgets('a tap on the head of a pin picks its token', (tester) async {
    await resume(tester, choice);
    final board = tester.getRect(find.byType(GameBoard));
    final square = board.width / boardSquares;
    await tester.tapAt(
      board.topLeft + (tokenPlace(red, 1, 20) - const Offset(0, 0.65)) * square,
    );
    await tester.pump();
    expect(shownTurn(tester).token, 1);
    await wait(tester, 300);
  });

  testWidgets('a screen reader can choose a token too', (tester) async {
    await resume(tester, choice);
    tester.semantics.tap(find.semantics.byLabel('Red token 2, Square 21'));
    await tester.pump();
    expect(shownTurn(tester).token, 1);
    await wait(tester, 300);
  });

  testWidgets('what asks for a tap moves, unless animations are off', (
    tester,
  ) async {
    for (final isStill in [false, true]) {
      await resume(tester, choice, isStill: isStill);
      await wait(tester, 2000);
      expect(tester.hasRunningAnimations, !isStill);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a cut is told and the token goes back', (tester) async {
    await resume(tester, capture);
    final victim = tester.getCenter(token(green, 0));
    await wait(tester, 50);
    await wait(tester, 310);
    await wait(tester, 100);
    expect(find.text('Cut!'), findsOneWidget);
    expect(tester.getCenter(token(green, 0)), isNot(victim));
    // The message goes by itself.
    await tester.pump(pillDuration);
    await wait(tester, 200);
    expect(find.text('Cut!'), findsNothing);
  });

  // Frame by frame, as each hop of a token is heard where it lands.
  Future<void> watch(WidgetTester tester, int milliseconds) async {
    for (var passed = 0; passed < milliseconds; passed += 50) {
      await wait(tester, 50);
    }
  }

  testWidgets('a throw, each hop, a cut and getting home sound', (
    tester,
  ) async {
    await resume(tester, matchOf(), isStill: false);
    await tester.pump(personRollWait);
    await tester.tap(panel(red));
    await tester.pump();
    expect(playedSounds, [Sound.roll]);
    // It ends with the die.
    expect(playedLength, shownTurn(tester).wait);
    await tester.pumpWidget(const SizedBox());

    final homing = matchOf(
      die: 2,
      tokens: {
        red: [54, -1, -1, -1],
      },
    );
    for (final (match, ending) in [
      (capture, Sound.cut),
      (homing, Sound.home),
    ]) {
      await resume(tester, match, isStill: false);
      await watch(tester, 800);
      // The last landing and the end of the move fall on the same frame.
      expect(playedSounds, unorderedEquals([Sound.move, Sound.move, ending]));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('nothing sounds when sound is off', (tester) async {
    useStorage({...savedGame(capture), 'sound': false});
    await startApp(tester, isStill: false);
    await tester.tap(find.byTooltip('Continue'));
    await watch(tester, 1200);
    expect(playedSounds, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a bot turn is noted quietly and takes no tap', (tester) async {
    await resume(
      tester,
      matchOf(
        die: 2,
        bots: {green},
        tokens: {
          red: [10, 56, 56, 56],
        },
      ),
    );
    await wait(tester, 50);
    await wait(tester, 310);
    await wait(tester, 100);
    expect(find.text("Green's turn"), findsOneWidget);
    expect(arrows(), findsNothing);
    final before = shownTurn(tester);
    await tester.tap(panel(green));
    expect(shownTurn(tester), same(before));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a ring marks each token that can move, and no other', (
    tester,
  ) async {
    for (final (match, rings) in [
      (matchOf(die: 6), 4),
      (choice, 2),
      // One token would pass Home, and two are still in the yard.
      (
        matchOf(
          die: 6,
          tokens: {
            red: [53, 10, 20, -1],
          },
        ),
        3,
      ),
    ]) {
      await resume(tester, match);
      expect(
        tester.widget<PulseRings>(find.byType(PulseRings)).spots,
        hasLength(rings),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the first roll of a bot is saved', (tester) async {
    useStorage(savedName);
    await startApp(tester);
    unawaited(
      tester
          .element(find.byType(HomeScreen))
          .pushNamed(AppRoute.game.name, extra: matchOf(bots: {red})),
    );
    await tester.pumpAndSettle();
    expect(await readSavedMatch(), isNull);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(await readSavedMatch(), isNotNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a roll that moves nothing stays saved until it was shown', (
    tester,
  ) async {
    for (final (match, pause) in [
      (matchOf(die: 3), noMovesPause),
      (matchOf(die: 6, consecutiveSixes: 3), threeSixesPause),
    ]) {
      await resume(tester, match);
      expect((await readSavedMatch())?.die, match.die);
      await tester.pump(pause);
      final saved = await readSavedMatch();
      expect(saved?.die, isNull);
      expect(saved?.activeSeat.color, green);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('closing the app never gives a new roll', (tester) async {
    await resume(tester, matchOf());
    await tester.pump(personRollWait);
    await tester.tap(panel(red));
    await tester.pump();
    final rolled = shownTurn(tester).die;
    await tester.pumpWidget(const SizedBox());

    // The app starts again with what the phone holds.
    await startApp(tester);
    await tester.tap(find.byTooltip('Continue'));
    await tester.pump();
    await wait(tester, 300);
    final turn = shownTurn(tester);
    expect(turn.phase, isNot(TurnPhase.waitingForRoll));
    expect(turn.die, rolled);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a match in the background is saved and waits', (tester) async {
    await resume(tester, lone);
    await SharedPreferencesAsync().remove('saved_match');

    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
    expect(await savedRedTokens(), isNotNull);
    final before = shownTurn(tester);
    await wait(tester, 5000);
    expect(shownTurn(tester), same(before));

    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await wait(tester, 1800);
    expect(shownTurn(tester), isNot(same(before)));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('bots wait while the rules are read', (tester) async {
    await resume(tester, lone);
    await tap(tester, find.byTooltip('How to play'));
    final before = shownTurn(tester);
    await wait(tester, 5000);
    expect(shownTurn(tester), same(before));
    await back(tester);
    await wait(tester, 1800);
    expect(shownTurn(tester), isNot(same(before)));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('back asks, and Leave leaves no bot running', (tester) async {
    await resume(tester, lone);
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Leave the game?'), findsOneWidget);
    // Bots wait for the answer.
    final before = shownTurn(tester);
    await wait(tester, 5000);
    expect(shownTurn(tester), same(before));
    await tap(tester, find.text('Cancel'));
    expect(find.byType(GameScreen), findsOneWidget);
    await wait(tester, 1800);
    expect(shownTurn(tester), isNot(same(before)));

    // The back button of the phone asks too.
    await back(tester);
    await tap(tester, find.text('Leave'));
    expect(find.byType(HomeScreen), findsOneWidget);
    final saved = await SharedPreferencesAsync().getString('saved_match');
    await wait(tester, 5000);
    expect(await SharedPreferencesAsync().getString('saved_match'), saved);
    expect(saved, isNotNull);
    // A timer left running would fail the test here.
  });

  Future<void> finish(WidgetTester tester) async {
    await wait(tester, 50);
    await wait(tester, 160);
    await tester.pumpAndSettle();
    expect(find.byType(GameOverScreen), findsOneWidget);
    expect(await readSavedMatch(), isNull);
  }

  testWidgets('a finished match shows the places and can be played again', (
    tester,
  ) async {
    await resume(tester, lastMove);
    await finish(tester);
    expect(find.text('Game Over'), findsOneWidget);
    for (final place in ['1st', '2nd', '3rd', '4th']) {
      expect(find.text(place), findsOneWidget);
    }
    expect(find.text('Cuts 0 • 6s 0'), findsNWidgets(4));
    final tops = [
      for (final name in ['Green', 'Yellow', 'Red', 'Blue'])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(tops, [...tops]..sort());

    await tap(tester, find.text('Play Again'));
    expect(find.byType(GameOverScreen), findsNothing);
    expect(shownTurn(tester).phase, TurnPhase.waitingForRoll);
    // Nothing is kept until a die is rolled, so Back asks nothing.
    expect(await savedRedTokens(), isNull);
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await resume(tester, lastMove);
    await finish(tester);
    await tap(tester, find.text('Home'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byTooltip('Continue'), findsNothing);
  });

  testWidgets('back on Game Over goes Home with no question', (tester) async {
    await resume(tester, lastMove);
    await finish(tester);
    await back(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a save that fails says so and play goes on', (tester) async {
    await resume(tester, choice);
    useFailingStorage();
    await tester.tap(token(red, 1));
    await tester.pump();
    await wait(tester, 300);
    expect(find.text(saveFailedMessage), findsOneWidget);
    expect(find.text('Turn: Green'), findsOneWidget);
  });
}
