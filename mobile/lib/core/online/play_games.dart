import 'package:games_services/games_services.dart';
import 'package:ludo/core/online/api_client.dart';

// The OAuth client ID of the game server in Play Games Services, not a secret. The server has the same one as PLAY_GAMES_CLIENT_ID.
const _serverClientId =
    '706601689207-4730946p9id8dr0vn8a5mkf0rhf8pbol.apps.googleusercontent.com';

// A one time code that tells the server who plays, or null with no Play Games sign in. Only tests replace these three, as the plugin needs Android.
Future<String?> Function() readPlayGamesCode = _readCode;
// Whether Play Games is signed in on this phone. It asks the player nothing.
Future<bool> Function() isPlayGamesSignedIn = _isSignedIn;
// The Play Games name of the player, who is asked to link first when not signed in (user choice). Null with no sign in.
Future<String?> Function() askPlayGamesName = _askName;

// coverage:ignore-start
Future<bool> _isSignedIn() async {
  try {
    return await GameAuth.isSignedIn.timeout(apiTimeLimit);
  } catch (_) {
    // As below: nothing here may stop the game.
    return false;
  }
}

Future<String?> _readCode() async {
  try {
    if (await _isSignedIn()) {
      return await GameAuth.getAuthCode(_serverClientId).timeout(apiTimeLimit);
    }
  } catch (_) {
    // Signing in is never needed to play, so nothing here may stop it.
  }
  return null;
}

Future<String?> _askName() async {
  Future<PlayerData?> player() => GameAuth.player.first.timeout(apiTimeLimit);
  try {
    var signedIn = await player();
    if (signedIn == null) {
      // No time limit, as Google's screen waits for the player.
      await GameAuth.signIn();
      signedIn = await player();
    }
    return signedIn?.displayName;
  } catch (_) {
    // Also when the player closes Google's screen.
    return null;
  }
}
// coverage:ignore-end
