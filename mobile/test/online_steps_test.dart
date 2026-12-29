import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/engine/turn_phase.dart';
import 'package:ludo/features/game/pulse_rings.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_server.dart';
import 'game_finders.dart';
import 'matches.dart';

// Online, messages can come late or together. Each step is still shown, and a tap shows at once.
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
  final walking = matchOf(
    die: 6,
    tokens: {
      red: [14, 56, 56, 56],
    },
  );

  Map<String, Object?> rolling(int version, int value) => turn(
    fresh,
    version: version,
    phase: TurnPhase.rolling,
    after: fresh.roll(value),
    die: value,
    waitMs: 800,
  );
  Map<String, Object?> noMove(int version, {int waitMs = 1200}) => turn(
    fresh.roll(3),
    version: version,
    phase: TurnPhase.checkingMoves,
    waitMs: waitMs,
  );
  final greenToRoll = turn(fresh.roll(3).passTurn(), version: 4, die: 3);
  final moving = turn(
    walking,
    version: 2,
    phase: TurnPhase.moving,
    after: walking.move(0),
    token: 0,
    waitMs: 900,
  );

  Future<FakeServer> open(WidgetTester tester, [Map<String, Object?>? first]) =>
      openOnline(tester, first ?? turn(fresh), isStill: false);

  Future<void> wait(WidgetTester tester, int milliseconds) async {
    await tester.pump(Duration(milliseconds: milliseconds));
    await tester.pump();
  }

  Offset placeOf(WidgetTester tester) => tester.getCenter(token(red, 0));

  testWidgets('a roll that comes with what follows is thrown first', (
    tester,
  ) async {
    final server = await open(tester);
    await say(tester, server, rolling(2, 3), noMove(3), greenToRoll);
    expect(shownTurn(tester).phase, TurnPhase.rolling);
    expect(dieCorner(tester), red);
    expect(diePainter(tester).progress.value, lessThan(1));
    await wait(tester, 800);
    expect(shownTurn(tester).phase, TurnPhase.checkingMoves);
    expect(dieCorner(tester), red);
    await wait(tester, 1200);
    expect(dieCorner(tester), green);
    await closeApp(tester);
  });

  testWidgets('a move that comes with what follows hops all the way', (
    tester,
  ) async {
    final server = await open(
      tester,
      turn(walking, phase: TurnPhase.checkingMoves, waitMs: 100),
    );
    await wait(tester, 100);
    final start = placeOf(tester);
    await say(tester, server, moving, turn(walking.move(0), version: 3));
    await wait(tester, 200);
    final early = (placeOf(tester) - start).distance;
    await wait(tester, 700);
    expect(early, lessThan((placeOf(tester) - start).distance / 2));
    expect(shownTurn(tester).phase, TurnPhase.waitingForRoll);
    await closeApp(tester);
  });

  testWidgets('a step sent again takes no new time', (tester) async {
    final server = await open(tester);
    await say(tester, server, rolling(2, 3), noMove(3));
    await say(tester, server, {
      ...noMove(3),
      'people': [
        person(me, 'Kabir', color: red),
        person(friend, 'Rohan', color: green, isOnline: false),
      ],
    });
    // Not on screen yet, so it waits for the roll all the same.
    expect(find.byIcon(Icons.wifi_off), findsNothing);
    await wait(tester, 800);
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    // On screen already, it shows at once.
    await say(tester, server, noMove(3));
    expect(find.byIcon(Icons.wifi_off), findsNothing);
    await wait(tester, 900);
    await say(tester, server, greenToRoll);
    expect(dieCorner(tester), green);
    await closeApp(tester);
  });

  testWidgets('a phone far behind jumps to the newest step', (tester) async {
    final server = await open(tester);
    await say(tester, server, rolling(2, 6));
    await wait(tester, 800);
    await say(tester, server, noMove(3, waitMs: 4000), rolling(4, 2));
    // The die throws again, to the newer number.
    expect(shownTurn(tester).die, 2);
    expect(diePainter(tester).die.frontAt(1), 2);
    await closeApp(tester);
  });

  testWidgets('a lost line drops what was not shown yet', (tester) async {
    final server = await open(tester);
    await say(tester, server, rolling(2, 3), noMove(3));
    server.socket.end(1012);
    await wait(tester, 2100);
    await say(tester, server, turn(fresh, version: 9, die: 5));
    expect(shownTurn(tester).die, 5);
    await closeApp(tester);
  });

  testWidgets('the time left counts from when it was told', (tester) async {
    final server = await openOnline(tester, turn(fresh));
    await say(
      tester,
      server,
      noMove(2, waitMs: 2000),
      turn(fresh, version: 3, timeLeftMs: 20000),
    );
    await wait(tester, 2000);
    expect(find.text('18s'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a tapped token moves at once, until the server says more', (
    tester,
  ) async {
    final server = await open(
      tester,
      turn(choice, version: 4, phase: TurnPhase.waitingForToken),
    );
    final start = placeOf(tester);
    await tester.tap(token(red, 0));
    await tester.pump();
    await wait(tester, 150);
    expect(shownTurn(tester).phase, TurnPhase.moving);
    expect(placeOf(tester), isNot(start));

    // The same step again, as when someone comes online, does not put it back.
    await say(
      tester,
      server,
      turn(choice, version: 4, phase: TurnPhase.waitingForToken),
    );
    expect(shownTurn(tester).phase, TurnPhase.moving);

    // The server did not take the tap, and a bot played instead.
    await say(
      tester,
      server,
      turn(
        choice,
        version: 5,
        phase: TurnPhase.waitingForToken,
        isBotPlaying: true,
      ),
    );
    await wait(tester, 300);
    expect(shownTurn(tester).phase, TurnPhase.waitingForToken);
    // Back on its square, and a little smaller, as it takes no tap now.
    expect((placeOf(tester) - start).distance, lessThan(2));
    await closeApp(tester);
  });

  testWidgets('a tapped die takes no second tap', (tester) async {
    final server = await open(tester);
    expect(arrows(), findsOneWidget);
    await tester.tap(panel(red));
    await tester.pump();
    expect(arrows(), findsNothing);
    // Lifted until the server tells the number.
    await tester.pump(fadeDuration);
    expect(diePainter(tester).held, greaterThan(0));
    await say(tester, server, turn(fresh));
    expect(arrows(), findsNothing);
    await tester.tap(panel(red));
    expect(server.socket.sent, hasLength(1));
    await closeApp(tester);
  });

  testWidgets('a game opened in the middle of a step plays it', (tester) async {
    await open(tester, rolling(2, 3));
    expect(diePainter(tester).progress.value, lessThan(1));
    await closeApp(tester);

    await open(tester, moving);
    final start = placeOf(tester);
    await wait(tester, 300);
    expect(placeOf(tester), isNot(start));
    await closeApp(tester);
  });

  testWidgets('while the line is down the host has no buttons', (tester) async {
    final over = finishedMatch();
    for (final (message, button) in [
      (turn(fresh), find.byTooltip('Remove a player')),
      (turn(over, phase: TurnPhase.gameOver), find.text('Play Again')),
    ]) {
      final server = await openOnline(tester, message);
      expect(button, findsOneWidget);
      server.socket.end(1012);
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      expect(find.text('Reconnecting...'), findsOneWidget);
      await closeApp(tester);
    }
  });

  testWidgets('while the line is down nothing asks for a tap', (tester) async {
    for (final message in [
      turn(fresh),
      turn(choice, phase: TurnPhase.waitingForToken),
    ]) {
      final server = await open(tester, message);
      server.socket.end(1012);
      await wait(tester, 100);
      expect(arrows(), findsNothing);
      expect(find.byType(PulseRings), findsNothing);
      await tester.tap(panel(red));
      await tester.tap(token(red, 0));
      expect(server.socket.sent, isEmpty);

      // The same step, told again once the line is back.
      await wait(tester, 2000);
      await say(tester, server, message);
      expect(
        arrows().evaluate().length + find.byType(PulseRings).evaluate().length,
        1,
      );
      await closeApp(tester);
    }
  });
}
