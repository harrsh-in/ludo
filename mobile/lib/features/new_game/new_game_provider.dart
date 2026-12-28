import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/features/new_game/bot_names.dart';
import 'package:ludo/features/new_game/new_game.dart';

// Forgotten when the screen closes, so every game starts with no colors and new bot names.
class NewGameNotifier extends Notifier<NewGame> {
  @override
  NewGame build() {
    final playerName = ref.read(playerNameProvider) ?? '';
    return NewGame.start(playerName, pickBotNames(playerName));
  }

  void change(NewGame Function(NewGame game) update) => state = update(state);
}

final newGameProvider = NotifierProvider.autoDispose<NewGameNotifier, NewGame>(
  NewGameNotifier.new,
);
