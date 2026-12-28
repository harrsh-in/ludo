import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'saved_match';

Future<LudoMatch?> readSavedMatch() async {
  try {
    final saved = await SharedPreferencesAsync().getString(_key);
    final match = saved == null ? null : LudoMatch.fromJson(jsonDecode(saved));
    // A finished match cannot be played on.
    return match == null || match.isOver ? null : match;
  } catch (_) {
    // Runs before the first frame, so a broken save of any kind must not keep the app from opening.
    return null;
  }
}

// The match that can be resumed (docs/LUDO_RULES.md section 9). Null when there is none.
class SavedMatch extends Notifier<LudoMatch?> {
  SavedMatch([this._saved]);

  final LudoMatch? _saved;

  @override
  LudoMatch? build() => _saved;

  // A finished match or null removes the save. The state changes first, so play goes on when storage fails.
  Future<void> save(LudoMatch? match) async {
    final unfinished = match == null || match.isOver ? null : match;
    state = unfinished;
    final storage = SharedPreferencesAsync();
    await (unfinished == null
        ? storage.remove(_key)
        : storage.setString(_key, jsonEncode(unfinished)));
  }
}

final savedMatchProvider = NotifierProvider<SavedMatch, LudoMatch?>(
  SavedMatch.new,
);

// [SavedMatch.save] for a screen, which tells the player when it fails.
Future<bool> saveMatchOrTell(
  BuildContext context,
  WidgetRef widgetRef,
  LudoMatch? match,
) => saveOrTell(
  ScaffoldMessenger.of(context),
  () => widgetRef.read(savedMatchProvider.notifier).save(match),
);
