import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// The online profile of this phone: the token that signs it in, the name the server has, and whether it is of a Play Games player rather than a guest.
typedef Session = ({
  String token,
  String playerId,
  String name,
  bool hasPlayGames,
});

const _storage = FlutterSecureStorage();
const _key = 'online_session';

Future<Session?> readSession() async {
  try {
    final saved = await _storage.read(key: _key);
    if (saved == null) return null;
    if (jsonDecode(saved) case final Map<String, Object?> json) {
      if (json case {
        'token': final String token,
        'playerId': final String playerId,
        'name': final String name,
      }) {
        return (
          token: token,
          playerId: playerId,
          name: name,
          // A guest saved with no such field.
          hasPlayGames: json['hasPlayGames'] == true,
        );
      }
    }
  } catch (_) {
    // A token that cannot be read, as after a change of the phone's keys, counts as signed out. It must not stop the app.
  }
  return null;
}

Future<void> saveSession(Session session) => _storage.write(
  key: _key,
  value: jsonEncode({
    'token': session.token,
    'playerId': session.playerId,
    'name': session.name,
    'hasPlayGames': session.hasPlayGames,
  }),
);

Future<void> clearSession() => _storage.delete(key: _key);
