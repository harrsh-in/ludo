import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'theme_mode';

Future<ThemeMode> readThemeChoice() async {
  try {
    final saved = await SharedPreferencesAsync().getString(_key);
    return ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
  } on Exception {
    // Runs before the first frame, so a choice that cannot be read must not keep the app from opening.
    return ThemeMode.system;
  }
}

// Light, dark, or as the phone is.
class ThemeChoice extends Notifier<ThemeMode> {
  ThemeChoice([this._saved = ThemeMode.system]);

  final ThemeMode _saved;

  @override
  ThemeMode build() => _saved;

  Future<void> choose(ThemeMode mode) async {
    await SharedPreferencesAsync().setString(_key, mode.name);
    state = mode;
  }
}

final themeChoiceProvider = NotifierProvider<ThemeChoice, ThemeMode>(
  ThemeChoice.new,
);
