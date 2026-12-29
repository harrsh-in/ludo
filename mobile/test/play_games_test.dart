import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/online/session.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/online/match_screen.dart';
import 'package:ludo/features/online/online_screen.dart';

import 'app_harness.dart';
import 'fake_server.dart';

const _signIn = 'POST /sessions/play-games';
const _delete = 'DELETE /players/me';

// The answer to a sign in that gives the profile of [name].
Map<String, Object?> _profile(String name) => {
  'token': 'linked',
  'player': {'id': me, 'name': name, 'hasPlayGames': true},
};

void main() {
  late FakeServer server;

  // Play Online of a phone signed in to Play Games, unless [code] is null, where the server answers a sign in with [answer].
  Future<void> openPlayOnline(
    WidgetTester tester, {
    Map<String, String> secrets = const {},
    String? code = 'code',
    (int, Object?)? answer,
    String? matchId,
  }) async {
    server = FakeServer()
      ..playGamesCode = code
      ..answer(
        'GET /matches/current',
        200,
        matchId == null ? {'matchId': null} : openMatch(),
      );
    if (answer case (final status, final body)) {
      server.answer(_signIn, status, body);
    }
    useStorage(savedName, secrets);
    await startApp(tester);
    server.requests.clear();
    server.bodies.clear();
    await tap(tester, find.text('Play Online'));
  }

  testWidgets('a new phone gets back its name and its running game', (
    tester,
  ) async {
    await openPlayOnline(
      tester,
      answer: (200, _profile('Kiara')),
      matchId: 'match-1',
    );

    expect(server.requests, [_signIn, 'GET /matches/current']);
    expect(server.bodies.first, {'authCode': 'code', 'name': 'Kabir'});
    expect((await readSession())?.hasPlayGames, isTrue);
    expect(find.byType(MatchScreen), findsOneWidget);
    server.answer('GET /matches/current', 200, {'matchId': null});
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Kiara'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a guest keeps the profile, and signs in only once', (
    tester,
  ) async {
    await openPlayOnline(
      tester,
      secrets: signedIn,
      answer: (200, _profile('Kabir')),
    );
    expect(server.requests, [_signIn, 'GET /matches/current']);
    expect(find.byType(OnlineScreen), findsOneWidget);
    expect((await readSession())?.token, 'linked');

    await tap(tester, find.byTooltip('Back'));
    server.requests.clear();
    await tap(tester, find.text('Play Online'));
    expect(server.requests, isEmpty);
    await closeApp(tester);
  });

  testWidgets('with no Play Games sign in, or a refused one, a guest plays', (
    tester,
  ) async {
    await openPlayOnline(tester, code: null);
    expect(server.requests, isEmpty);
    await closeApp(tester);

    await openPlayOnline(tester, answer: (401, {'code': 'PLAY_GAMES_REFUSED'}));
    await tap(tester, find.text('Create Game'));
    expect(server.requests, [_signIn, 'POST /players', 'POST /matches']);
    expect((await readSession())?.hasPlayGames, isFalse);
    await closeApp(tester);

    // An app that is not from Google Play is told why when its guest is refused.
    await openPlayOnline(tester, answer: (403, {'code': 'INTEGRITY_FAILED'}));
    server.refuse('POST /players', 403, 'INTEGRITY_FAILED');
    await tap(tester, find.text('Create Game'));
    expect(find.text('Install Ludo from Google Play.'), findsOneWidget);
    await closeApp(tester);

    // A token the server forgot is dropped.
    await openPlayOnline(
      tester,
      secrets: signedIn,
      answer: (401, {'code': 'SIGNED_OUT'}),
    );
    expect(await readSession(), isNull);
    await closeApp(tester);
  });

  testWidgets('the online profile is deleted from Settings, after a question', (
    tester,
  ) async {
    Future<void> openSettings({
      Map<String, String> secrets = const {},
      (int, Object?) answer = (204, null),
    }) async {
      server = FakeServer()
        ..answer('GET /matches/current', 200, {'matchId': null})
        ..answer(_delete, answer.$1, answer.$2);
      useStorage(savedName, secrets);
      await startApp(tester);
      await tap(tester, find.byTooltip('Settings'));
      server.requests.clear();
    }

    Future<void> delete(String choice) async {
      await tester.ensureVisible(find.text('Delete online profile'));
      await tap(tester, find.text('Delete online profile'));
      await tap(tester, find.text(choice));
    }

    // Nothing to delete with no profile.
    await openSettings();
    expect(find.text('Delete online profile'), findsNothing);
    await closeApp(tester);

    await openSettings(secrets: signedIn);
    await delete('Cancel');
    expect(server.requests, isEmpty);
    await delete('Delete');
    expect(server.requests, [_delete]);
    expect(await readSession(), isNull);
    expect(find.text('Delete online profile'), findsNothing);
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(HomeScreen), findsOneWidget);
    await closeApp(tester);

    // A profile the server no longer knows is gone too.
    await openSettings(
      secrets: signedIn,
      answer: (401, {'code': 'SIGNED_OUT'}),
    );
    await delete('Delete');
    expect(await readSession(), isNull);
    await closeApp(tester);

    await openSettings(
      secrets: signedIn,
      answer: (500, {'code': 'INTERNAL_ERROR'}),
    );
    await delete('Delete');
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    expect(await readSession(), isNotNull);
    await closeApp(tester);
  });
}
