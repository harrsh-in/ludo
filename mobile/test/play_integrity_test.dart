import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/online/api_client.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/online_api.dart';

import 'app_harness.dart';
import 'fake_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeServer server;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    server = FakeServer();
  });

  // The same example as in api/src/plugins/integrity.test.ts: both sides must make one hash.
  test('a proof is made for the method, path and body as sent', () async {
    await callApi('POST', '/players', body: {'name': 'कबीर'}, needsProof: true);

    expect(server.integrityCalls.single.method, 'token');
    expect(server.integrityCalls.single.arguments, {
      'cloudProject': 706601689207,
      'requestHash':
          '0de665e066c14efee5079e3d70ed3cb3b22e3f3e71125f6fc506125021bfe29d',
    });
    expect(server.proofs, ['proof']);
  });

  test('the proof of a signed in request is made for its login too', () async {
    server.answer('DELETE /players/me', 204);
    await callApi('DELETE', '/players/me', token: 'secret', needsProof: true);

    const content = 'DELETE\n/players/me\n\nBearer secret';
    expect(server.integrityCalls.single.arguments, {
      'cloudProject': 706601689207,
      'requestHash': '${sha256.convert(content.codeUnits)}',
    });
  });

  test('what gives a token, a game or a delete carries a proof', () async {
    server
      ..playGamesCode = 'code'
      ..answer('POST /sessions/play-games', 401, {'code': 'PLAY_GAMES_REFUSED'})
      ..answer('DELETE /matches/current', 204)
      ..answer('DELETE /players/me', 204);

    await createMatch('Kabir');
    await joinMatch('Kabir', '012345');
    await currentMatch();
    await signInWithPlayGames('Kabir');
    await leaveMatch();
    await deleteProfile();

    expect(Map.fromIterables(server.requests, server.proofs), {
      'POST /players': 'proof',
      'POST /matches': 'proof',
      'POST /matches/join': 'proof',
      'GET /matches/current': null,
      'POST /sessions/play-games': 'proof',
      'DELETE /matches/current': null,
      'DELETE /players/me': 'proof',
    });
  });

  test('a request goes on when Google Play gives no proof', () async {
    for (final answer in <String? Function()>[
      () => null,
      () => throw PlatformException(code: '-3'),
    ]) {
      server.integrityAnswer = answer;
      await callApi('POST', '/players', needsProof: true);
    }

    expect(server.requests, ['POST /players', 'POST /players']);
    expect(server.proofs, [null, null]);
  });

  test('Google Play shows its screen for a refusal it can fix', () async {
    for (final code in ['PLAY_PROTECT', 'OVERLAY_APP']) {
      server.refuse('POST /players', 403, code);
      await expectLater(
        callApi('POST', '/players', needsProof: true),
        throwsA(isA<ApiError>()),
      );
    }

    expect(server.integrityCalls.map((call) => call.method), [
      'token',
      'fix',
      'token',
    ]);
    expect(server.integrityCalls[1].arguments, {
      'cloudProject': 706601689207,
      'fix': 'getStrongIntegrity',
    });
  });

  testWidgets('Google Play is first asked when Play Online opens', (
    tester,
  ) async {
    useStorage(savedName);
    await startApp(tester);
    expect(server.integrityCalls, isEmpty);

    await tap(tester, find.text('Play Online'));
    expect(server.integrityCalls.map((call) => call.method), ['prepare']);
    await closeApp(tester);
  });
}
