import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/online/session.dart';
import 'package:ludo/core/widgets/color_choice.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:ludo/core/widgets/waiting_note.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/online/open_seat_row.dart';
import 'package:ludo/features/online/person_row.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fake_server.dart';
import 'matches.dart';

void main() {
  final alone = lobby([person(me, 'Kabir')]);
  final ready = lobby(twoPeople);

  bool canStart(WidgetTester tester) => tester
      .widget<FilledButton>(find.widgetWithText(FilledButton, 'Start Game'))
      .enabled;
  Finder choice(String color) => find.widgetWithText(ColorChoice, color);

  testWidgets('the code, who is in, and what the host still needs', (
    tester,
  ) async {
    final server = await openOnline(tester, alone);
    expect(find.text('Game code'), findsOneWidget);
    expect(find.bySemanticsLabel('Game code 0 1 2 3 4 5'), findsOneWidget);
    expect(find.widgetWithText(Panel, '1 of 4'), findsOneWidget);
    expect(find.text('Host, You, Tap to pick a color'), findsOneWidget);
    expect(find.byType(OpenSeatRow), findsNWidgets(3));
    expect(find.text('Wait for a friend to join.'), findsOneWidget);
    expect(canStart(tester), isFalse);

    await hear(
      tester,
      server,
      lobby([
        person(me, 'Kabir', color: red),
        person(friend, 'Rohan', isOnline: false),
      ]),
    );
    expect(find.text('Away'), findsOneWidget);
    expect(find.text('Every player needs a color to start.'), findsOneWidget);
    expect(canStart(tester), isFalse);

    await hear(tester, server, ready);
    expect(find.widgetWithText(Panel, '2 of 4'), findsOneWidget);
    expect(canStart(tester), isTrue);
    await tap(tester, find.text('Start Game'));
    expect(server.socket.sent, [
      {'type': 'start'},
    ]);
    await closeApp(tester);
  });

  testWidgets('the others wait for the host', (tester) async {
    await openOnline(tester, lobby(twoPeople, hostId: friend));
    expect(find.text('Waiting for Rohan to start'), findsOneWidget);
    expect(find.text('Start Game'), findsNothing);
    expect(find.byTooltip('Remove Rohan'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a color is picked from the ones that are free', (tester) async {
    final server = await openOnline(tester, ready);
    await tap(tester, find.widgetWithText(PersonRow, 'Kabir'));
    // Green is the friend's, and the own color stays.
    expect(
      find.descendant(of: choice('Green'), matching: find.text('Rohan')),
      findsOneWidget,
    );
    await tap(tester, choice('Red'));
    expect(server.socket.sent, isEmpty);

    await tap(tester, find.widgetWithText(PersonRow, 'Kabir'));
    // Taken while the sheet is open.
    await hear(
      tester,
      server,
      lobby([...twoPeople, person('third', 'Kiara', color: blue)]),
    );
    expect(
      find.descendant(of: choice('Blue'), matching: find.text('Kiara')),
      findsOneWidget,
    );
    await tap(tester, choice('Yellow'));
    expect(server.socket.sent, [
      {'type': 'pickColor', 'color': 'YELLOW'},
    ]);
    expect(find.byType(ColorChoice), findsNothing);
    await closeApp(tester);
  });

  testWidgets('the host removes a person after a question', (tester) async {
    final server = await openOnline(tester, ready);
    await tap(tester, find.byTooltip('Remove Rohan'));
    expect(find.text('They cannot join this game again.'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(server.socket.sent, isEmpty);

    await tap(tester, find.byTooltip('Remove Rohan'));
    await tap(tester, find.text('Remove'));
    expect(server.socket.sent, [
      {'type': 'removePlayer', 'playerId': friend},
    ]);
    await closeApp(tester);
  });

  testWidgets('Share sends the link and the code', (tester) async {
    final shared = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) async {
        shared.add((call.arguments as Map<Object?, Object?>)['text']);
        return null;
      },
    );
    await openOnline(tester, ready);
    await tap(tester, find.text('Share'));
    expect(shared, [
      'Join my Ludo game: https://ludo.harrsh.com/join/012345\nCode: 012345',
    ]);
    await closeApp(tester);
  });

  testWidgets('a share sheet that does not open is told', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) => throw PlatformException(code: 'share'),
    );
    await openOnline(tester, ready);
    await tap(tester, find.text('Share'));
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('back asks whether to keep the seat', (tester) async {
    var server = await openOnline(tester, ready);
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Leave the game?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Leave'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(server.socket.sent, isEmpty);
    expect(server.socket.isClosed, isTrue);
    await closeApp(tester);

    server = await openOnline(tester, ready);
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Leave for good'));
    expect(server.socket.sent, [
      {'type': 'leave'},
    ]);
    // Home once the server has let go, and with no word about it.
    expect(find.byType(HomeScreen), findsNothing);
    server.answer('GET /matches/current', 200, {'matchId': null});
    server.socket.end(4003);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Play Online'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a lost line is opened again, with a growing wait', (
    tester,
  ) async {
    final server = await openOnline(tester, ready);
    server.socket.fail();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(WaitingNote, 'Reconnecting...'), findsOneWidget);
    // Nothing the server has to hear takes a tap.
    expect(canStart(tester), isFalse);
    expect(find.byTooltip('Remove Rohan'), findsNothing);
    await tap(tester, find.widgetWithText(PersonRow, 'Kabir'));
    expect(find.byType(ColorChoice), findsNothing);
    // The server cannot be told to free the seat.
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Leave for good'));
    expect(find.text('No internet. Try again.'), findsOneWidget);
    // It had opened, so the server is not asked whether the game is there.
    expect(server.requests, ['GET /matches/current']);

    await tester.pump(const Duration(seconds: 2));
    expect(server.sockets, hasLength(2));
    // It does not open, and there is no network to ask on either.
    server
      ..isDown = true
      ..socket.end();
    for (final wait in [3, 5, 9, 16, 16]) {
      await tester.pump(Duration(seconds: wait));
      await tester.pumpAndSettle();
      server.socket.end();
      await tester.pumpAndSettle();
    }
    expect(server.sockets, hasLength(7));

    await tester.pump(const Duration(seconds: 16));
    await hear(tester, server, ready);
    expect(find.text('Reconnecting...'), findsNothing);
    // The waits start over.
    server.socket.end();
    await tester.pump(const Duration(seconds: 2));
    expect(server.sockets, hasLength(9));
    await closeApp(tester);
  });

  testWidgets('a game that is gone closes its screen', (tester) async {
    for (final (status, body, words) in <(int, Object?, String)>[
      (200, {'matchId': null}, 'This game has ended.'),
      (426, {'code': 'UPDATE_REQUIRED'}, 'Please update the app.'),
      (401, {'code': 'SIGNED_OUT'}, 'This game has ended.'),
    ]) {
      final server = await openOnline(tester, null);
      server.answer('GET /matches/current', status, body);
      server.socket.end();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text(words), findsOneWidget);
      await closeApp(tester);
    }
  });

  testWidgets('a game that is there is tried again', (tester) async {
    final server = await openOnline(tester, null);
    server.socket.end();
    await tester.pumpAndSettle();
    expect(find.text('Reconnecting...'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(server.sockets, hasLength(2));
    await closeApp(tester);
  });

  testWidgets('a close by the server says why, and ends it', (tester) async {
    for (final (code, words) in [
      (1008, 'Too many tries. Wait a minute.'),
      (4001, 'This game is open on another phone.'),
      (4002, 'The host removed you from this game.'),
      (4003, 'This game has ended.'),
      (4004, 'This game has ended.'),
    ]) {
      final server = await openOnline(tester, ready);
      // A question on screen goes with the game.
      await tap(tester, find.byTooltip('Back'));
      server.socket.end(code);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Leave the game?'), findsNothing);
      expect(find.text(words), findsOneWidget);
      // Signed out: the profile is forgotten.
      expect(await readSession(), code == 4004 ? isNull : isNotNull);
      await tester.pump(const Duration(seconds: 30));
      expect(server.sockets, hasLength(1));
      await closeApp(tester);
    }
  });

  testWidgets('a game with no profile to sign in with ends at once', (
    tester,
  ) async {
    final server = FakeServer();
    useStorage(savedName, signedIn);
    await startApp(tester);
    await clearSession();
    await tap(tester, find.text('Return'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('This game has ended.'), findsOneWidget);
    expect(server.sockets, isEmpty);
    await closeApp(tester);
  });

  testWidgets('the line is closed while the app is out of sight', (
    tester,
  ) async {
    final server = await openOnline(tester, ready);
    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
    expect(server.socket.isClosed, isTrue);
    await tester.pump(const Duration(seconds: 30));
    expect(server.sockets, hasLength(1));

    await send(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pumpAndSettle();
    expect(server.sockets, hasLength(2));
    await hear(tester, server, ready);
    expect(find.text('Reconnecting...'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('what the server could not do is told, and junk is left out', (
    tester,
  ) async {
    final server = await openOnline(tester, ready);
    server.socket.say({'type': 'error', 'code': 'IN_A_MATCH', 'message': 'No'});
    await tester.pumpAndSettle();
    expect(
      find.text('You are in another game. Find it on Home.'),
      findsOneWidget,
    );
    for (final junk in <Object?>[
      'text',
      {'type': 'news'},
      {
        'type': 'lobby',
        'code': '1',
        'hostId': me,
        'people': [5],
      },
    ]) {
      await hear(tester, server, junk);
    }
    expect(find.byType(PersonRow), findsNWidgets(2));
    await closeApp(tester);
  });

  testWidgets('a lobby fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openOnline(
      tester,
      lobby([
        person(me, 'Wwwwwwwwwwwwww'),
        person(friend, 'Wwwwwwwwwwwwww', color: red),
      ]),
      screen: const Size(320, 480),
    );
    expect(find.byType(PersonRow), findsNWidgets(2));
    await closeApp(tester);
  });
}
