import 'dart:collection';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/api_client.dart';
import 'package:ludo/core/online/session.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:ludo/core/widgets/waiting_note.dart';
import 'package:ludo/features/home/game_card.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/online/match_screen.dart';
import 'package:ludo/features/online/online_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fake_server.dart';
import 'matches.dart';

// Secure storage that fails, as after the keys of the phone changed. Only [_readable] can still be read.
class _BrokenSecrets extends MapBase<String, String> {
  _BrokenSecrets([this._readable]);

  final Map<String, String>? _readable;

  @override
  String? operator [](Object? key) => _readable == null
      ? throw PlatformException(code: 'keys')
      : _readable[key];

  @override
  void operator []=(String key, String value) =>
      throw PlatformException(code: 'keys');

  @override
  void clear() {}

  @override
  Iterable<String> get keys => const [];

  @override
  String? remove(Object? key) => null;
}

void main() {
  late FakeServer server;

  // The server says this phone is in no game.
  Future<void> open(
    WidgetTester tester, {
    Map<String, String> secrets = const {},
  }) async {
    server = FakeServer()
      ..answer('GET /matches/current', 200, {'matchId': null});
    useStorage(savedName, secrets);
    await startApp(tester);
  }

  Future<void> openPlayOnline(
    WidgetTester tester, {
    Map<String, String> secrets = const {},
  }) async {
    await open(tester, secrets: secrets);
    server.requests.clear();
    server.bodies.clear();
    await tap(tester, find.text('Play Online'));
  }

  Future<void> join(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(TextField), code);
    await tester.pump();
    await tap(tester, find.text('Join'));
  }

  testWidgets('a phone with no profile asks the server nothing', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Play Online'), findsOneWidget);
    expect(server.requests, isEmpty);
    expectNoScroll(tester);
    await closeApp(tester);
  });

  testWidgets('both open games are shown the same way, and fit', (
    tester,
  ) async {
    server = FakeServer();
    useStorage(savedGame(matchOf()), signedIn);
    await startApp(tester);
    expect(find.byType(GameCard), findsNWidgets(2));
    expect(find.byTooltip('Continue'), findsNWidgets(2));
    expect(find.text('New game'), findsNWidgets(2));
    expectNoScroll(tester);
    await closeApp(tester);

    // A small phone with large text: an overflow fails the test by itself.
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await startApp(tester, screen: const Size(320, 480));
    expect(find.byTooltip('Continue'), findsNWidgets(2));
    await closeApp(tester);
  });

  testWidgets('Continue opens the online game, and Back asks Home anew', (
    tester,
  ) async {
    server = FakeServer()
      ..answer('GET /matches/current', 200, openMatch(isStarted: false));
    useStorage(savedName, signedIn);
    await startApp(tester);
    expect(find.text('Not started yet'), findsOneWidget);

    await tap(tester, find.byTooltip('Continue'));
    expect(find.byType(MatchScreen), findsOneWidget);
    expect(find.widgetWithText(WaitingNote, 'Connecting...'), findsOneWidget);
    expect(server.socket.address, endsWith('/matches/$matchId/socket'));
    expect(server.socket.address, startsWith('wss://'));

    // Asked again on the way back.
    server.answer('GET /matches/current', 200, {'matchId': null});
    await tap(tester, find.byTooltip('Back'));
    expect(server.socket.isClosed, isTrue);
    expect(find.byTooltip('Continue'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('the cross quits the online game, after a question', (
    tester,
  ) async {
    server = FakeServer()..answer('DELETE /matches/current', 204);
    useStorage(savedName, signedIn);
    await startApp(tester);
    await tap(tester, find.byTooltip('Quit online game'));
    expect(
      find.text('A bot will play for you. You cannot come back.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Cancel'));
    expect(server.requests, ['GET /matches/current']);

    server.isDown = true;
    await tap(tester, find.byTooltip('Quit online game'));
    await tap(tester, find.text('Quit'));
    expect(find.text('No internet. Try again.'), findsOneWidget);
    expect(find.byTooltip('Continue'), findsOneWidget);

    server
      ..isDown = false
      ..answer('GET /matches/current', 200, {'matchId': null});
    await tap(tester, find.byTooltip('Quit online game'));
    await tap(tester, find.text('Quit'));
    expect(server.requests, contains('DELETE /matches/current'));
    expect(find.byTooltip('Continue'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('New game quits the open online game, after a question', (
    tester,
  ) async {
    server = FakeServer()..answer('DELETE /matches/current', 204);
    useStorage(savedName, signedIn);
    await startApp(tester);
    Future<void> startNew() async {
      await tap(tester, find.text('New game'));
      await tap(tester, find.text('Start new'));
    }

    await tap(tester, find.text('New game'));
    expect(
      find.text(
        'Your open game will be quit. A bot will play for you. You cannot come back.',
      ),
      findsOneWidget,
    );
    await tap(tester, find.text('Cancel'));
    expect(server.requests, ['GET /matches/current']);

    server.isDown = true;
    await startNew();
    expect(find.text('No internet. Try again.'), findsOneWidget);
    expect(find.byType(OnlineScreen), findsNothing);
    // The message goes, as it lies over the card.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    server
      ..isDown = false
      ..answer('GET /matches/current', 200, {'matchId': null});
    await startNew();
    expect(server.requests, contains('DELETE /matches/current'));
    expect(find.byType(OnlineScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the profile is made at the first game, and used again', (
    tester,
  ) async {
    await openPlayOnline(tester);
    expect(server.requests, isEmpty);

    await tap(tester, find.text('Create Game'));
    expect(server.requests, ['POST /players', 'POST /matches']);
    expect(server.bodies.first, {'name': 'Kabir'});
    expect((await readSession())?.token, 'secret');
    expect(find.byType(MatchScreen), findsOneWidget);

    // Back from the game goes Home, not to Play Online.
    server.answer('GET /matches/current', 200, {'matchId': null});
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(HomeScreen), findsOneWidget);
    server.requests.clear();
    await tap(tester, find.text('Play Online'));
    await join(tester, '012345');
    expect(server.requests, ['POST /matches/join']);
    expect(server.bodies.last, {'code': '012345'});
    await closeApp(tester);
  });

  testWidgets('Join takes six digits and nothing else', (tester) async {
    await openPlayOnline(tester, secrets: signedIn);
    bool canJoin() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Join'))
        .enabled;

    await tester.enterText(find.byType(TextField), '12a45');
    await tester.pump();
    expect(canJoin(), isFalse);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.byType(OnlineScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), '0123456');
    await tester.pump();
    expect(canJoin(), isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(server.bodies.last, {'code': '012345'});
    await closeApp(tester);
  });

  testWidgets('making a game and joining one are apart, on one screen', (
    tester,
  ) async {
    await openPlayOnline(tester);
    final create = tester.getRect(
      find.widgetWithText(Panel, 'Create a new game'),
    );
    final join = tester.getRect(find.widgetWithText(Panel, 'Join with a code'));
    expect(join.top - create.bottom, space24);
    expectNoScroll(tester);
    await closeApp(tester);
  });

  testWidgets('a typed code is still there after a join that failed', (
    tester,
  ) async {
    await openPlayOnline(tester, secrets: signedIn);
    server
      ..refuse('POST /matches/join', 404, 'CODE_NOT_FOUND')
      ..delays['POST /matches/join'] = const Duration(seconds: 2);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump();
    await tester.tap(find.text('Join'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Joining the game...'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(WaitingNote), findsNothing);
    expect(find.text('000000'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a new name is sent before the next game', (tester) async {
    await openPlayOnline(
      tester,
      secrets: {
        'online_session': jsonEncode({
          'token': 'secret',
          'playerId': me,
          'name': 'Old',
        }),
      },
    );
    await tap(tester, find.text('Create Game'));
    expect(
      server.requests,
      containsAllInOrder(['PATCH /players/me', 'POST /matches']),
    );
    expect((await readSession())?.name, 'Kabir');
    await closeApp(tester);
  });

  testWidgets('a name changed in Settings is sent, now or later', (
    tester,
  ) async {
    Future<void> rename(String name) async {
      await tap(tester, find.text('Your name'));
      await tester.enterText(find.byType(TextField), name);
      await tester.pump();
      await tap(tester, find.text('Save name'));
    }

    await open(tester);
    await tap(tester, find.byTooltip('Settings'));
    await rename('Kiara');
    // No profile, so nothing to tell.
    expect(server.requests, isEmpty);
    await closeApp(tester);

    await open(tester, secrets: signedIn);
    await tap(tester, find.byTooltip('Settings'));
    server.requests.clear();
    await rename('Kiara ');
    expect(server.requests, ['PATCH /players/me']);
    expect(server.bodies.last, {'name': 'Kiara'});

    server.isDown = true;
    await rename('Navya');
    expect((await readSession())?.name, 'Kiara');
    await closeApp(tester);
  });

  testWidgets('a sent name that cannot be noted raises nothing', (
    tester,
  ) async {
    await open(tester, secrets: signedIn);
    FlutterSecureStorage.setMockInitialValues(_BrokenSecrets(signedIn));
    await tap(tester, find.byTooltip('Settings'));
    server.requests.clear();
    await tap(tester, find.text('Your name'));
    await tester.enterText(find.byType(TextField), 'Kiara');
    await tester.pump();
    await tap(tester, find.text('Save name'));
    expect(server.requests, ['PATCH /players/me']);
    await closeApp(tester);
  });

  testWidgets('a token the server forgot gives a new profile', (tester) async {
    await openPlayOnline(tester, secrets: signedIn);
    server.answers['POST /matches'] = [
      (401, {'code': 'SIGNED_OUT'}),
      (201, {'matchId': matchId}),
    ];
    await tap(tester, find.text('Create Game'));
    expect(server.requests, [
      'POST /matches',
      'POST /players',
      'POST /matches',
    ]);
    expect(find.byType(MatchScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('what goes wrong is told in simple words', (tester) async {
    await openPlayOnline(tester, secrets: signedIn);
    for (final (status, body, words) in <(int, Object?, String)>[
      (404, {'code': 'CODE_NOT_FOUND'}, 'No game has this code.'),
      (409, {'code': 'MATCH_FULL'}, 'This game is full.'),
      (403, {'code': 'REMOVED'}, 'The host removed you from this game.'),
      (426, {'code': 'UPDATE_REQUIRED'}, 'Please update the app.'),
      (429, {'code': 'TOO_MANY_REQUESTS'}, 'Too many tries. Wait a minute.'),
      (
        409,
        {'code': 'IN_A_MATCH'},
        'You are in another game. Find it on Home.',
      ),
      (403, {'code': 'INTEGRITY_FAILED'}, 'Install Ludo from Google Play.'),
      (
        503,
        {'code': 'INTEGRITY_UNAVAILABLE'},
        'Cannot check the app now. Try again later.',
      ),
      (403, {'code': 'PHONE_ONLY'}, 'Online play needs a phone or tablet.'),
      (
        403,
        {'code': 'RISKY_APP'},
        'Close apps that can see your screen, then try again.',
      ),
      (
        403,
        {'code': 'OVERLAY_APP'},
        'Stop apps that draw over the screen, then try again.',
      ),
      (
        403,
        {'code': 'PLAY_PROTECT'},
        'Turn on Play Protect, scan, and remove harmful apps.',
      ),
      (
        403,
        {'code': 'OLD_SECURITY_UPDATE'},
        'Update the security of your phone first.',
      ),
      (429, {'code': 'TOO_MANY_CHECKS'}, 'Too many tries. Try again later.'),
      (500, {'code': 'INTERNAL_ERROR'}, 'Something went wrong. Try again.'),
      // Pages and answers that are not of the server.
      (502, '<html>', 'No internet. Try again.'),
      (500, '[]', 'No internet. Try again.'),
      (500, <String, Object?>{}, 'No internet. Try again.'),
      (200, <String, Object?>{}, 'No internet. Try again.'),
    ]) {
      server.answer('POST /matches/join', status, body);
      await join(tester, '000000');
      expect(find.text(words), findsOneWidget);
      expect(find.byType(OnlineScreen), findsOneWidget);
      // The message goes, as a long one lies over the button.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
    server.isDown = true;
    await tap(tester, find.text('Create Game'));
    expect(find.text('No internet. Try again.'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a new game takes the place of the open one, after a question', (
    tester,
  ) async {
    await openPlayOnline(tester, secrets: signedIn);
    server
      ..answer('GET /matches/current', 200, openMatch(isStarted: false))
      ..answer('DELETE /matches/current', 204)
      ..refuse('POST /matches', 409, 'IN_A_MATCH');
    await tap(tester, find.text('Create Game'));
    expect(find.text('Start a new game?'), findsOneWidget);
    expect(
      find.text('Your open game will be quit. It ends for everyone.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Cancel'));
    expect(server.requests, isNot(contains('DELETE /matches/current')));
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(Panel), findsNWidgets(2));

    server.requests.clear();
    server.answers['POST /matches'] = [
      (409, {'code': 'IN_A_MATCH'}),
      (201, {'matchId': matchId}),
    ];
    await tap(tester, find.text('Create Game'));
    await tap(tester, find.text('Start new'));
    expect(server.requests, [
      'POST /matches',
      'GET /matches/current',
      'DELETE /matches/current',
      'POST /matches',
    ]);
    expect(find.byType(MatchScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a server that answers too late counts as no internet', (
    tester,
  ) async {
    await openPlayOnline(tester, secrets: signedIn);
    server.delays['POST /matches'] = apiTimeLimit * 2;
    await tester.tap(find.text('Create Game'));
    await tester.pump(const Duration(seconds: 1));
    // A spinner stands in place of the buttons and the field.
    expect(find.byType(WaitingNote), findsOneWidget);
    expect(find.text('Making your game...'), findsOneWidget);
    expect(find.byType(Panel), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('No internet. Try again.'), findsOneWidget);
    // The answer that nobody waits for.
    await tester.pump(const Duration(seconds: 10));
    await closeApp(tester);
  });

  testWidgets('a game made after Back still shows on Home', (tester) async {
    await openPlayOnline(tester, secrets: signedIn);
    server.delays['POST /matches'] = const Duration(seconds: 5);
    await tester.tap(find.text('Create Game'));
    await tester.pump();
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Play Online'), findsOneWidget);

    server.answer('GET /matches/current', 200, openMatch());
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byTooltip('Continue'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a sign up with no answer to read is not kept', (tester) async {
    await openPlayOnline(tester);
    server.answer('POST /players', 201, <String, Object?>{});
    await tap(tester, find.text('Create Game'));
    expect(find.text('No internet. Try again.'), findsOneWidget);
    expect(await readSession(), isNull);
    await closeApp(tester);
  });

  testWidgets('storage that fails does not keep the app from opening', (
    tester,
  ) async {
    server = FakeServer();
    useStorage(savedName);
    FlutterSecureStorage.setMockInitialValues(_BrokenSecrets());
    await startApp(tester);
    expect(find.text('Play Online'), findsOneWidget);

    await tap(tester, find.text('Play Online'));
    await tap(tester, find.text('Create Game'));
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a saved profile that cannot be read counts as none', (
    tester,
  ) async {
    for (final saved in ['nonsense', '{}']) {
      await open(tester, secrets: {'online_session': saved});
      expect(find.text('Play Online'), findsOneWidget);
      expect(server.requests, isEmpty);
      await closeApp(tester);
    }
  });
}
