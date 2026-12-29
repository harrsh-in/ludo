import 'package:ludo/core/online/api_client.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/play_games.dart';
import 'package:ludo/core/online/session.dart';

// The requests of online play. A guest profile is made at the first game made or joined, never before (user choice).

// The lobby or game a person is in.
typedef OpenMatch = ({String matchId, bool isStarted, bool isHost});

// Takes over the profile of the Play Games player, or gives the guest of this phone to that player. The name of that profile, or null when nothing changed.
Future<String?> signInWithPlayGames(String name) async {
  final session = await readSession();
  if (session?.hasPlayGames ?? false) return null;
  final code = await readPlayGamesCode();
  if (code == null) return null;
  try {
    final answer = await callApi(
      'POST',
      '/sessions/play-games',
      token: session?.token,
      body: {'authCode': code, 'name': name},
      needsProof: true,
    );
    return (await _keep(answer)).name;
  } on ApiError catch (error) {
    // Signing in is never needed to play, so the phone stays as it was. A token the server forgot goes.
    if (error.code == ApiError.signedOut) await clearSession();
    return null;
  }
}

// Removes the profile and all the server holds of it.
Future<void> deleteProfile() async {
  final session = await readSession();
  if (session == null) return;
  try {
    await callApi(
      'DELETE',
      '/players/me',
      token: session.token,
      needsProof: true,
    );
  } on ApiError catch (error) {
    // The server no longer knows it, so it is gone.
    if (error.code != ApiError.signedOut) rethrow;
  }
  await clearSession();
}

Future<String> createMatch(String name) => _asPlayer(
  name,
  (token) async => _matchId(
    await callApi('POST', '/matches', token: token, needsProof: true),
  ),
);

Future<String> joinMatch(String name, String code) => _asPlayer(
  name,
  (token) async => _matchId(
    await callApi(
      'POST',
      '/matches/join',
      token: token,
      body: {'code': code},
      needsProof: true,
    ),
  ),
);

// The lobby or game this phone is in, or null. A phone with no profile is in none, so the server is not asked.
Future<OpenMatch?> currentMatch() async {
  final session = await readSession();
  if (session == null) return null;
  final answer = await callApi('GET', '/matches/current', token: session.token);
  return switch (answer) {
    {
      'matchId': final String matchId,
      'isStarted': final bool isStarted,
      'isHost': final bool isHost,
    } =>
      (matchId: matchId, isStarted: isStarted, isHost: isHost),
    _ => null,
  };
}

// Gives up the seat in that game for good.
Future<void> leaveMatch() async {
  final session = await readSession();
  if (session == null) return;
  await callApi('DELETE', '/matches/current', token: session.token);
}

// A name changed in Settings. When it cannot be sent now, it is sent before the next game.
Future<void> sendNewName(String name) async {
  final session = await readSession();
  if (session == null) return;
  try {
    await _rename(session, name);
  } on Exception {
    // The server or the storage failed. Sent again by the next game made or joined, as the saved name still differs.
  }
}

String _matchId(Map<String, Object?> answer) => switch (answer['matchId']) {
  final String matchId => matchId,
  _ => throw const ApiError(ApiError.noNetwork),
};

Future<Session> _signUp(String name) async => _keep(
  await callApi('POST', '/players', body: {'name': name}, needsProof: true),
);

// Keeps the profile that a sign up or a sign in answers with.
Future<Session> _keep(Map<String, Object?> answer) async {
  if (answer case {
    'token': final String token,
    'player': {
      'id': final String playerId,
      'name': final String name,
      'hasPlayGames': final bool hasPlayGames,
    },
  }) {
    final session = (
      token: token,
      playerId: playerId,
      name: name,
      hasPlayGames: hasPlayGames,
    );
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
    hasPlayGames: session.hasPlayGames,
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
