import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/features/game/local_game.dart';
import 'package:ludo/features/game/turn.dart';

// The game on screen: the one of this phone, or one of the server.
abstract class GameNotifier extends Notifier<Turn> {
  // A tap on the die. It counts only when this phone is due to roll.
  void roll();

  // A tap on a token. It counts only when this phone is choosing and the token can move.
  void chooseToken(int token);
}

// Online play puts its own game in its place, for its screens only.
final gameProvider = NotifierProvider.autoDispose<GameNotifier, Turn>(
  LocalGame.new,
  dependencies: const [],
);
