import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/widgets/color_choice.dart';
import 'package:ludo/core/widgets/die_painter.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:ludo/features/game/game_board.dart';
import 'package:ludo/features/game/game_body.dart';
import 'package:ludo/features/game/player_panel.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/game_over/game_over_screen.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/online/person_row.dart';
import 'package:ludo/features/online/time_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fake_server.dart';
import 'matches.dart';

void main() {
  // Red is this phone, Green the friend.
  final fresh = matchOf(bots: {yellow, blue});
  final choice = matchOf(
    die: 2,
    bots: {yellow, blue},
    tokens: {
      red: [10, 20, -1, -1],
    },
  );
  const home = [56, 56, 56, 56];
  final over = matchOf(
    tokens: {red: home, green: home, yellow: home},
    ranks: {green: 1, yellow: 2, red: 3, blue: 4},
  );

  Finder panel(SeatColor color) => find.byWidgetPredicate(
    (widget) => widget is PlayerPanel && widget.color == color,
  );
  Finder token(SeatColor color, int index) =>
      find.byKey(ValueKey((color, index)));
  Finder arrows() => find.byWidgetPredicate(
    (widget) =>
        widget is Icon &&
        (widget.icon == Icons.arrow_left || widget.icon == Icons.arrow_right),
  );
  Turn shown(WidgetTester tester) =>
      tester.widget<GameBody>(find.byType(GameBody)).turn;

  // Animations are off unless given, so the arrow that asks for a tap rests.
  Future<void> say(
    WidgetTester tester,
    FakeServer server,
    Map<String, Object?> message,
  ) async {
    server.socket.say(message);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('the own die takes one tap, and only when it is due', (
    tester,
  ) async {
    final server = await openOnline(tester, turn(fresh, waitMs: 500));
    expect(arrows(), findsNothing);
    await say(tester, server, turn(fresh, version: 2));
    expect(arrows(), findsOneWidget);
    expect(find.bySemanticsLabel('Red • Tap to roll'), findsOneWidget);
    await tester.tap(panel(red));
    await tester.tap(panel(red));
    await tester.pump();
    expect(server.socket.sent, [
      {'type': 'roll', 'version': 2},
    ]);

    // The next message opens it again.
    await say(tester, server, turn(fresh, version: 3));
    await tester.tap(panel(red));
    expect(server.socket.sent, hasLength(2));
    await closeApp(tester);
  });

  testWidgets('the turn of the friend takes no tap', (tester) async {
    final theirs = matchOf(turn: green, bots: {yellow, blue});
    final server = await openOnline(tester, turn(theirs));
    expect(arrows(), findsNothing);
    expect(find.bySemanticsLabel('Waiting for Green'), findsOneWidget);
    await tester.tap(panel(green));
    expect(server.socket.sent, isEmpty);

    final picking = matchOf(
      die: 2,
      turn: green,
      tokens: {
        green: [10, 20, -1, -1],
      },
    );
    await say(
      tester,
      server,
      turn(picking, version: 2, phase: TurnPhase.waitingForToken),
    );
    await tester.tap(token(green, 0), warnIfMissed: false);
    expect(server.socket.sent, isEmpty);
    await closeApp(tester);
  });

  testWidgets('a token is picked once', (tester) async {
    final server = await openOnline(
      tester,
      turn(choice, version: 4, phase: TurnPhase.waitingForToken),
    );
    await tester.tap(token(red, 0));
    await tester.tap(token(red, 1));
    expect(server.socket.sent, [
      {'type': 'move', 'version': 4, 'token': 0},
    ]);
    await closeApp(tester);
  });

  testWidgets('the steps are shown as they come, and sent again quietly', (
    tester,
  ) async {
    final server = await openOnline(tester, turn(fresh), isStill: false);
    expect(find.text("Red's turn"), findsOneWidget);

    final rolling = turn(
      fresh,
      version: 2,
      phase: TurnPhase.rolling,
      after: fresh.roll(3),
      die: 3,
      waitMs: 800,
    );
    await say(tester, server, rolling);
    expect(playedSounds, [Sound.roll]);
    expect(shown(tester).rollTime, const Duration(milliseconds: 800));
    await say(tester, server, rolling);
    expect(playedSounds, [Sound.roll]);

    // An older state than the one on screen is dropped.
    await say(tester, server, turn(fresh, version: 1));
    expect(shown(tester).phase, TurnPhase.rolling);

    await tester.pump(const Duration(seconds: 2));
    await say(
      tester,
      server,
      turn(fresh.roll(3), version: 3, phase: TurnPhase.checkingMoves),
    );
    expect(find.text('No move'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await say(
      tester,
      server,
      turn(fresh.roll(3), version: 3, phase: TurnPhase.checkingMoves),
    );
    expect(find.text('No move'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a move hops, and a cut sounds once', (tester) async {
    final before = matchOf(
      die: 2,
      tokens: {
        red: [14, 56, 56, 56],
        green: [3, -1, -1, -1],
      },
    );
    final server = await openOnline(
      tester,
      turn(before, phase: TurnPhase.checkingMoves, waitMs: 100),
      isStill: false,
    );
    final start = tester.getCenter(token(red, 0));
    final moving = turn(
      before,
      version: 2,
      phase: TurnPhase.moving,
      after: before.move(0),
      token: 0,
      waitMs: 300,
    );
    await say(tester, server, moving);
    await say(tester, server, moving);
    expect(tester.getCenter(token(red, 0)), isNot(start));
    await say(tester, server, turn(before.move(0), version: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(playedSounds.where((sound) => sound == Sound.cut), hasLength(1));
    await closeApp(tester);
  });

  testWidgets('the time left runs down, or stands still', (tester) async {
    for (final isStill in [true, false]) {
      await openOnline(
        tester,
        turn(fresh, timeLeftMs: 12000),
        isStill: isStill,
      );
      expect(find.byType(TimeBar), findsOneWidget);
      expect(find.text('12s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(isStill ? '12s' : '9s'), findsOneWidget);
      await closeApp(tester);
    }
  });

  testWidgets('a bot that took the turn over is named', (tester) async {
    final server = await openOnline(
      tester,
      turn(choice, phase: TurnPhase.waitingForToken, isBotPlaying: true),
    );
    expect(find.text('A bot is playing this turn'), findsOneWidget);
    expect(find.bySemanticsLabel('A bot is playing for Red'), findsOneWidget);
    await tester.tap(token(red, 0));
    expect(server.socket.sent, isEmpty);
    await closeApp(tester);
  });

  testWidgets('a person who is away is marked, and a lost line told', (
    tester,
  ) async {
    final server = await openOnline(
      tester,
      turn(
        fresh,
        people: [
          person(me, 'Kabir', color: red),
          person(friend, 'Rohan', color: green, isOnline: false),
        ],
      ),
    );
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    expect(find.bySemanticsLabel('Away'), findsOneWidget);

    server.socket.end(1012);
    await tester.pumpAndSettle();
    expect(find.text('Reconnecting...'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the host removes a player after a question', (tester) async {
    final server = await openOnline(tester, turn(fresh));
    await tester.tap(find.byTooltip('Remove a player'));
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(PersonRow, 'Rohan'));
    expect(find.text('A bot plays their seat from now on.'), findsOneWidget);
    await tap(tester, find.text('Remove'));
    expect(server.socket.sent, [
      {'type': 'removePlayer', 'playerId': friend},
    ]);

    // Nobody left to remove, and a friend who is not the host never could.
    await say(
      tester,
      server,
      turn(fresh, version: 2, people: [person(me, 'Kabir', color: red)]),
    );
    expect(find.byTooltip('Remove a player'), findsNothing);
    await say(tester, server, turn(fresh, version: 3, hostId: friend));
    expect(find.byTooltip('Remove a player'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('the list to remove from follows who is away', (tester) async {
    final server = await openOnline(tester, turn(fresh));
    await tester.tap(find.byTooltip('Remove a player'));
    await tester.pumpAndSettle();
    await say(
      tester,
      server,
      turn(
        fresh,
        version: 2,
        people: [
          person(me, 'Kabir', color: red),
          person(friend, 'Rohan', color: green, isOnline: false),
        ],
      ),
    );
    expect(find.text('Away'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the rules open, and back asks', (tester) async {
    final server = await openOnline(tester, turn(fresh));
    await tester.tap(find.byTooltip('How to play'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
      find.text('Leave keeps your seat. With Leave for good, a bot takes it.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Leave'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(server.socket.isClosed, isTrue);
    await closeApp(tester);
  });

  testWidgets('the host can play again, and the lobby comes back', (
    tester,
  ) async {
    final server = await openOnline(
      tester,
      turn(over, phase: TurnPhase.gameOver),
    );
    expect(find.byType(GameOverScreen), findsOneWidget);
    // A finished game is not the current one, and is still tried again.
    server.answer('GET /matches/current', 200, {'matchId': null});
    server.socket.end();
    await tester.pump(const Duration(seconds: 2));
    server.socket.end();
    await tester.pumpAndSettle();
    expect(find.byType(GameOverScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await hear(tester, server, turn(over, phase: TurnPhase.gameOver));

    await tap(tester, find.text('Play Again'));
    expect(server.socket.sent, [
      {'type': 'playAgain'},
    ]);
    await hear(tester, server, lobby(twoPeople, code: '999999'));
    expect(find.bySemanticsLabel('Game code 9 9 9 9 9 9'), findsOneWidget);
    expect(find.byType(ColorChoice), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a lobby after Play Again that is gone ends', (tester) async {
    final server = await openOnline(
      tester,
      turn(over, phase: TurnPhase.gameOver),
    );
    await hear(tester, server, lobby(twoPeople));
    server.answer('GET /matches/current', 200, {'matchId': null});
    server.socket.end();
    await tester.pump(const Duration(seconds: 3));
    server.socket.end();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the die shows a roll that was missed', (tester) async {
    final server = await openOnline(tester, turn(fresh, die: 2));
    await say(tester, server, turn(fresh, version: 2, die: 5));
    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(DieView),
        matching: find.byType(CustomPaint),
      ),
    );
    expect((paint.painter as DiePainter).die.frontAt(1), 5);
    await closeApp(tester);
  });

  testWidgets('the others wait for the host to play again', (tester) async {
    final server = await openOnline(
      tester,
      turn(over, phase: TurnPhase.gameOver, hostId: friend),
    );
    expect(find.text('The host can start again.'), findsOneWidget);
    expect(find.text('Play Again'), findsNothing);
    server.answer('GET /matches/current', 200, {'matchId': null});
    await tap(tester, find.text('Home'));
    expect(find.byType(HomeScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('all of it fits a short phone', (tester) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final (screen, textScale) in const [
      (Size(320, 480), 2.0),
      (Size(360, 640), 1.0),
    ]) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      await openOnline(tester, turn(fresh, timeLeftMs: 20000), screen: screen);
      // An overflow would fail the test.
      final board = tester.getRect(find.byType(GameBoard));
      expect(board.width, closeTo(board.height, 0.001));
      expect(find.byType(DieView), findsOneWidget);
      await closeApp(tester);
    }
  });

  testWidgets('a match the app cannot read is left out', (tester) async {
    final server = await openOnline(tester, turn(fresh));
    await say(tester, server, {...turn(fresh, version: 2), 'phase': 'dancing'});
    expect(shown(tester).phase, TurnPhase.waitingForRoll);
    expect(shown(tester).match, isA<LudoMatch>());
    await closeApp(tester);
  });
}
