import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/match_socket.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/online/server_message.dart';
import 'package:ludo/core/online/session.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/online/room.dart';
import 'package:ludo/features/online/turn_queue.dart';

// Listens to one game, and sends it what the player does (docs/ONLINE.md). The line closes with its last screen.
class RoomNotifier extends Notifier<Room> {
  RoomNotifier(this.matchId);

  final String matchId;
  MatchSocket? _socket;
  var _version = 0;
  var _isLeaving = false;
  late final _turns = TurnQueue(
    (turn) => state = state.copyWith(game: turn, isLost: false),
  );

  @override
  Room build() {
    ref.onDispose(() {
      _turns.clear();
      _socket?.close();
    });
    unawaited(_open());
    return const Room();
  }

  void pickColor(SeatColor color) => _send('pickColor', {'color': color.code});

  void start() => _send('start');

  void roll(int version) => _send('roll', {'version': version});

  void move(int version, int token) =>
      _send('move', {'version': version, 'token': token});

  void removePlayer(String playerId) =>
      _send('removePlayer', {'playerId': playerId});

  void playAgain() => _send('playAgain');

  // False when the line is down, so the server cannot be told. The game ends here once it has let go.
  bool leaveForGood() {
    if (state.game == null || state.isLost) return false;
    _isLeaving = true;
    _send('leave');
    return true;
  }

  Future<void> _open() async {
    final session = await readSession();
    if (!ref.mounted) return;
    if (session == null) return _end(ApiError.signedOut);
    state = state.copyWith(myId: session.playerId);
    _socket = MatchSocket(
      matchId,
      session.token,
      onMessage: _hear,
      onLost: () {
        _isLeaving = false;
        _turns.clear();
        state = state.copyWith(isLost: true);
      },
      onEnd: _end,
    );
  }

  void _send(String type, [Map<String, Object?> data = const {}]) =>
      _socket?.send({'type': type, ...data});

  void _hear(ServerMessage message) {
    switch (message) {
      case ErrorMessage():
        state = state.copyWith(error: message);
      // An older state than the one on screen.
      case TurnMessage(:final version) when version < _version:
        return;
      case TurnMessage(:final version):
        _version = version;
        _turns.add(message);
      case LobbyMessage():
        _turns.clear();
        state = state.copyWith(game: message, isLost: false);
    }
  }

  void _end(String code) {
    _turns.clear();
    _socket?.close();
    _socket = null;
    if (code == ApiError.signedOut) unawaited(clearSession());
    state = state.copyWith(end: (words: _isLeaving ? null : onlineWords(code)));
  }
}

final roomProvider = NotifierProvider.autoDispose
    .family<RoomNotifier, Room, String>(RoomNotifier.new);
