import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/online/server_message.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/online/room_provider.dart';

// The game as the server runs it: each step it tells is shown, and a tap is sent and shown at once.
class OnlineGame extends GameNotifier {
  OnlineGame(this.matchId);

  final String matchId;
  var _version = 0;
  // A tap the server has not answered yet.
  var _hasTapped = false;

  @override
  Turn build() {
    ref.listen(
      roomProvider(matchId).select((room) => (room.game, room.isLost)),
      (_, next) {
        final (game, isLost) = next;
        if (isLost) {
          // A tap may be lost with the line, so what comes next is taken as it is.
          _hasTapped = false;
          state = state.copyWith(isLost: true, isRollAsked: false);
        } else if (game is TurnMessage) {
          // The same step told again does not undo a tap the server has not answered.
          state = _hasTapped && game.version == _version
              ? state.copyWith(awaySeats: _awaySeats(game))
              : _turnOf(game);
        }
      },
    );
    // This game is only made once the server has told a turn.
    return _turnOf(ref.read(roomProvider(matchId)).game as TurnMessage);
  }

  @override
  void roll() {
    if (!state.canRoll) return;
    _hasTapped = true;
    ref.read(roomProvider(matchId).notifier).roll(_version);
    state = state.copyWith(isRollAsked: true);
  }

  @override
  void chooseToken(int token) {
    if (!state.canChoose(token)) return;
    _hasTapped = true;
    ref.read(roomProvider(matchId).notifier).move(_version, token);
    // The move is known here by the same rules, so it starts at once. The next step of the server is always right.
    state = state.startMove(token);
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
      awaySeats: _awaySeats(game),
    );
  }

  Set<SeatColor> _awaySeats(TurnMessage game) => {
    for (final person in game.people)
      if (!person.isOnline) ?person.color,
  };
}
