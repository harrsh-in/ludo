import 'package:ludo/core/online/api_client.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/session.dart';

// The requests of online play. A profile is made at the first game made or joined, never before (user choice).

Future<String> createMatch(String name) => _asPlayer(
  name,
  (token) async => _matchId(await callApi('POST', '/matches', token: token)),
);

Future<String> joinMatch(String name, String code) => _asPlayer(
  name,
  (token) async => _matchId(
    await callApi('POST', '/matches/join', token: token, body: {'code': code}),
  ),
);

// The lobby or game this phone is in, or null. A phone with no profile is in none, so the server is not asked.
Future<String?> currentMatch() async {
  final session = await readSession();
  if (session == null) return null;
  final answer = await callApi('GET', '/matches/current', token: session.token);
  return answer['matchId'] as String?;
}

// A name changed in Settings. When it cannot be sent now, it is sent before the next game.
Future<void> sendNewName(String name) async {
  final session = await readSession();
  if (session == null) return;
  try {
    await _rename(session, name);
  } on ApiError {
    // Sent again by the next game made or joined, as the saved name still differs.
  }
}

String _matchId(Map<String, Object?> answer) => switch (answer['matchId']) {
  final String matchId => matchId,
  _ => throw const ApiError(ApiError.noNetwork),
};

Future<Session> _signUp(String name) async {
  final answer = await callApi('POST', '/players', body: {'name': name});
  if (answer case {
    'token': final String token,
    'player': {'id': final String playerId},
  }) {
    final session = (token: token, playerId: playerId, name: name);
    await saveSession(session);
    return session;
  }
  throw const ApiError(ApiError.noNetwork);
}

Future<void> _rename(Session session, String name) async {
  if (session.name == name) return;
  await callApi(
    'PATCH',
    '/players/me',
    token: session.token,
    body: {'name': name},
  );
  await saveSession((
    token: session.token,
    playerId: session.playerId,
    name: name,
  ));
}

// [action] with a profile that has this name. A token the server no longer knows is forgotten, and it is done once more with a new profile.
Future<T> _asPlayer<T>(
  String name,
  Future<T> Function(String token) action,
) async {
  Future<T> attempt() async {
    final session = await readSession() ?? await _signUp(name);
    await _rename(session, name);
    return action(session.token);
  }

  try {
    return await attempt();
  } on ApiError catch (error) {
    if (error.code != ApiError.signedOut) rethrow;
    await clearSession();
    return attempt();
  }
}
