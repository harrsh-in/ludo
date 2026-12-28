import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// What the server takes as a name (docs/ONLINE.md): 14 letters as a person sees them, in at most 100 characters, none of them a control character.
const playerNameMaxLength = 14;
const _maxNameUnits = 100;
final _controlCharacters = RegExp(r'\p{Cc}', unicode: true);
const _key = 'player_name';

// [name] cut down to that. No letter is cut in half.
String fitName(String name) {
  var fitted = '';
  for (final letter
      in name
          .replaceAll(_controlCharacters, '')
          .characters
          .take(playerNameMaxLength)) {
    if (fitted.length + letter.length > _maxNameUnits) break;
    fitted += letter;
  }
  return fitted;
}

Future<String?> readPlayerName() async {
  try {
    return await SharedPreferencesAsync().getString(_key);
  } on Exception {
    // Runs before the first frame, so a name that cannot be read must not keep the app from opening.
    return null;
  }
}

// The profile on this phone. Null until a name is saved.
class PlayerName extends Notifier<String?> {
  PlayerName([this._saved]);

  final String? _saved;

  @override
  String? build() => _saved;

  Future<void> save(String name) async {
    final trimmed = name.trim();
    await SharedPreferencesAsync().setString(_key, trimmed);
    state = trimmed;
  }
}

final playerNameProvider = NotifierProvider<PlayerName, String?>(
  PlayerName.new,
);
