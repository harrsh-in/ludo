import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The longest name of a seat (docs/LUDO_UI_SPEC.md).
const playerNameMaxLength = 14;
const _key = 'player_name';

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
