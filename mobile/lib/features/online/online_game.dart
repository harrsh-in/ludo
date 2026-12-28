import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/online/server_message.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/online/room_provider.dart';

// The game as the server runs it: each message is the step on screen, and a tap is only sent.
class OnlineGame extends GameNotifier {
  OnlineGame(this.matchId);

  final String matchId;
  var _version = 0;
  // One tap until the next message, so a second one is not sent.
  var _hasTapped = false;

  @override
  Turn build() {
    ref.listen(roomProvider(matchId).select((room) => room.game), (_, game) {
      if (game is TurnMessage) state = _turnOf(game);
    });
    // This game is only made once the server has told a turn.
    return _turnOf(ref.read(roomProvider(matchId)).game as TurnMessage);
  }

  @override
  void roll() {
    if (!state.canRoll || _hasTapped) return;
    _hasTapped = true;
    ref.read(roomProvider(matchId).notifier).roll(_version);
  }

  @override
  void chooseToken(int token) {
    if (!state.canChoose(token) || _hasTapped) return;
    _hasTapped = true;
    ref.read(roomProvider(matchId).notifier).move(_version, token);
  }

  Turn _turnOf(TurnMessage game) {
    _version = game.version;
    _hasTapped = false;
    return Turn(
      game.match,
      game.phase,
      after: game.after,
      token: game.token,
      die: game.die,
      wait: game.wait,
      isBotPlaying: game.isBotPlaying,
      mySeat: ref.read(roomProvider(matchId)).me?.color,
      awaySeats: {
        for (final person in game.people)
          if (!person.isOnline) ?person.color,
      },
    );
  }
}
