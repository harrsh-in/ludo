import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/features/game/game_notifier.dart';
import 'package:ludo/features/game/local_game.dart';
import 'package:ludo/features/game/turn.dart';

// Online play puts its own game in its place, for its screens only.
final gameProvider = NotifierProvider.autoDispose<GameNotifier, Turn>(
  LocalGame.new,
  dependencies: const [],
);
