import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/online/match_screen.dart';
import 'package:ludo/features/online/online_screen.dart';
import 'package:ludo/features/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fake_server.dart';
import 'matches.dart';

const _link = 'https://ludo.harrsh.com/join/012345';

// What another app can send that must not open a screen of the game.
const _others = [
  'https://ludo.harrsh.com/join/12345',
  'https://ludo.harrsh.com/join/1234567',
  'https://ludo.harrsh.com/join/12a456',
  'https://ludo.harrsh.com/join/012345/more',
  'https://ludo.harrsh.com/join/',
  'https://ludo.harrsh.com/settings',
  'https://ludo.harrsh.com/welcome?from=/settings',
  'https://ludo.harrsh.com/online',
  '/settings',
  '/join/012345',
];

// The same, with letters that cannot be decoded.
const _broken = [
  'https://ludo.harrsh.com/join/%FF',
  'https://ludo.harrsh.com/join/012345?from=%FF',
];

void main() {
  late FakeServer server;

  // A phone with a profile name, unless [saved] says other, opened by [address].
  Future<void> startAt(
    WidgetTester tester,
    String address, {
    Map<String, Object> saved = savedName,
  }) async {
    server = FakeServer()
      ..answer('GET /matches/current', 200, {'matchId': null});
    tester.platformDispatcher.defaultRouteNameTestValue = address;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    useStorage(saved, signedIn);
    await startApp(tester);
  }

  // A link tapped while the app is open, as Android hands it over.
  Future<void> open(WidgetTester tester, String address) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': address}),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  String typed(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller?.text ?? '';

  testWidgets('a link fills the code, and joins only after a tap', (
    tester,
  ) async {
    await startAt(tester, _link);
    expect(find.byType(OnlineScreen), findsOneWidget);
    expect(typed(tester), '012345');
    expect(server.requests, isNot(contains('POST /matches/join')));

    await tap(tester, find.text('Join'));
    expect(server.bodies.last, {'code': '012345'});
    expect(find.byType(MatchScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('Back from a link goes Home', (tester) async {
    await startAt(tester, '$_link?utm_source=chat');
    expect(typed(tester), '012345');
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(HomeScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('any other start address opens Home', (tester) async {
    for (final address in [..._others, ..._broken]) {
      await startAt(tester, address);
      expect(find.byType(HomeScreen), findsOneWidget, reason: address);
      expect(find.byType(OnlineScreen), findsNothing, reason: address);
      await closeApp(tester);
    }
  });

  testWidgets('a link opens while the app is open, and a second one too', (
    tester,
  ) async {
    await startAt(tester, '/');
    await open(tester, _link);
    expect(typed(tester), '012345');
    await open(tester, 'https://ludo.harrsh.com/join/654321');
    expect(typed(tester), '654321');

    for (final address in _others.where((other) => other.startsWith('http'))) {
      await open(tester, address);
      expect(find.byType(HomeScreen), findsOneWidget, reason: address);
      expect(find.byType(OnlineScreen), findsNothing, reason: address);
    }
    await closeApp(tester);
  });

  testWidgets('a link during a game on this phone keeps that game', (
    tester,
  ) async {
    await startAt(tester, '/', saved: savedGame(matchOf()));
    await tap(tester, find.byTooltip('Continue'));
    await open(tester, _link);
    expect(typed(tester), '012345');
    await tap(tester, find.byTooltip('Back'));
    expect(find.byTooltip('Continue'), findsOneWidget);
    await closeApp(tester);
  });

  Future<void> saveName(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'Kabir');
    await tester.pump();
    await tap(tester, find.text('Save name'));
  }

  testWidgets('a link that cannot be read opens Home in an open app too', (
    tester,
  ) async {
    for (final address in _broken) {
      await startAt(tester, _link);
      await open(tester, address);
      // Listeners of Flutter itself report it, and nothing else happens there.
      expect(tester.takeException(), isNotNull);
      expect(find.byType(HomeScreen), findsOneWidget, reason: address);
      expect(find.byType(OnlineScreen), findsNothing, reason: address);
      await closeApp(tester);

      // On the name screen, the name can still be saved.
      await startAt(tester, '/', saved: const {});
      await open(tester, address);
      expect(tester.takeException(), isNotNull);
      await saveName(tester);
      expect(find.byType(HomeScreen), findsOneWidget, reason: address);
      await closeApp(tester);
    }
  });

  testWidgets('a link on the first start waits for the name', (tester) async {
    await startAt(tester, _link, saved: const {});
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await saveName(tester);
    expect(typed(tester), '012345');
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(HomeScreen), findsOneWidget);
    await closeApp(tester);

    // One tapped while the name screen is open.
    await startAt(tester, '/', saved: const {});
    await open(tester, _link);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await saveName(tester);
    expect(typed(tester), '012345');
    await closeApp(tester);
  });
}
