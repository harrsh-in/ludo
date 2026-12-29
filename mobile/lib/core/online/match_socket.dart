import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:ludo/core/online/api_address.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/online/online_socket.dart';
import 'package:ludo/core/online/server_message.dart';
import 'package:ludo/engine/secure_rng.dart';
import 'package:ludo/features/game/turn_phase.dart';

// The close codes after which the phone does not connect again, and what each means.
const _ends = {
  1008: ApiError.tooManyRequests,
  4001: ApiError.replaced,
  4002: ApiError.removed,
  4003: ApiError.matchNotFound,
  4004: ApiError.signedOut,
};

// The waits before each new try, the last one from then on. A random part keeps phones apart.
const _retrySeconds = [1, 2, 4, 8, 15];

// The line to one game. After a loss it connects again, and it is closed while the app is out of sight.
class MatchSocket {
  MatchSocket(
    this.matchId,
    this._token, {
    required this.onMessage,
    required this.onLost,
    required this.onEnd,
  }) {
    _lifecycle = AppLifecycleListener(onHide: _pause, onShow: _resume);
    _connect();
  }

  final String matchId;
  final String _token;
  final ValueChanged<ServerMessage> onMessage;
  // The line is down, and a new try follows.
  final VoidCallback onLost;
  // Over for good, with the code that says why.
  final ValueChanged<String> onEnd;

  late final AppLifecycleListener _lifecycle;
  OnlineSocket? _socket;
  Timer? _retry;
  var _tries = 0;
  var _isPaused = false;
  var _isClosed = false;
  var _isFinished = false;

  // Lost when the line is down. The next message holds the full state, so the player taps again.
  void send(Map<String, Object?> message) => _socket?.send(jsonEncode(message));

  void close() {
    _isClosed = true;
    _lifecycle.dispose();
    _drop();
  }

  void _pause() {
    _isPaused = true;
    _drop();
    onLost();
  }

  void _resume() {
    _isPaused = false;
    _connect();
  }

  void _drop() {
    _retry?.cancel();
    _socket?.close();
    _socket = null;
  }

  void _connect() {
    // http becomes ws, and https wss.
    final server = apiAddress.replaceFirst('http', 'ws');
    final socket = openSocket('$server/matches/$matchId/socket', _token);
    _socket = socket;
    var hasHeard = false;
    // What an old socket still says is ignored.
    socket.messages.listen(
      (text) {
        final message = ServerMessage.parse(text);
        if (socket != _socket || message == null) return;
        hasHeard = true;
        _tries = 0;
        // A lobby after Play Again is not a finished game.
        if (message is GameMessage) {
          _isFinished =
              message is TurnMessage && message.phase == TurnPhase.gameOver;
        }
        onMessage(message);
      },
      // The end of the stream follows an error.
      onError: (Object _) {},
      onDone: () {
        if (socket == _socket) _lose(socket.closeCode, hasHeard: hasHeard);
      },
    );
  }

  Future<void> _lose(int? closeCode, {required bool hasHeard}) async {
    _socket = null;
    if (_ends[closeCode] case final code?) return onEnd(code);
    onLost();
    // It never opened: the game may be gone.
    final gone = hasHeard ? null : await _whyGone();
    // Closed, hidden or connected again while the server was asked.
    if (_isClosed || _isPaused || _socket != null) return;
    if (gone != null) return onEnd(gone);
    final seconds =
        _retrySeconds[_tries < _retrySeconds.length
            ? _tries++
            : _retrySeconds.length - 1];
    _retry = Timer(
      Duration(seconds: seconds) + SecureGameRng.delay((0, 1000)),
      _connect,
    );
  }

  // Null while the game may still be there.
  Future<String?> _whyGone() async {
    try {
      // A finished game is not the current one, but it is still there.
      return (await currentMatch())?.matchId == matchId || _isFinished
          ? null
          : ApiError.matchNotFound;
    } on ApiError catch (error) {
      return const {
            ApiError.updateRequired,
            ApiError.signedOut,
          }.contains(error.code)
          ? error.code
          : null;
    }
  }
}
