import 'dart:convert';

import 'package:ludo/core/online/person.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/turn_phase.dart';

// What the server says on the socket of a game (docs/ONLINE.md).
sealed class ServerMessage {
  const ServerMessage();

  // Null for a message this app cannot read.
  static ServerMessage? parse(Object? text) {
    try {
      return switch (jsonDecode(text as String)) {
        {
          'type': 'lobby',
          'code': final String code,
          'hostId': final String hostId,
          'people': final List<Object?> people,
        } =>
          LobbyMessage(
            code: code,
            hostId: hostId,
            people: [for (final person in people) Person.fromJson(person)],
          ),
        {
          'type': 'turn',
          'version': final int version,
          'phase': final String phase,
          'match': final Object match,
          'after': final Object? after,
          'token': final int? token,
          'die': final int? die,
          'waitMs': final int? waitMs,
          'timeLeftMs': final int? timeLeftMs,
          'isBotPlaying': final bool isBotPlaying,
          'hostId': final String hostId,
          'people': final List<Object?> people,
        } =>
          TurnMessage(
            version: version,
            phase: TurnPhase.values.byName(phase),
            match: LudoMatch.fromJson(match),
            after: after == null ? null : LudoMatch.fromJson(after),
            token: token,
            die: die,
            wait: _duration(waitMs),
            timeLeft: _duration(timeLeftMs),
            isBotPlaying: isBotPlaying,
            hostId: hostId,
            people: [for (final person in people) Person.fromJson(person)],
          ),
        {'type': 'error', 'code': final String code} => ErrorMessage(code),
        _ => null,
      };
    } catch (_) {
      // Anything that does not read is left out. The next message holds the full state again.
      return null;
    }
  }

  static Duration? _duration(int? milliseconds) =>
      milliseconds == null ? null : Duration(milliseconds: milliseconds);
}

// The state of a game, in the lobby or in play.
sealed class GameMessage extends ServerMessage {
  const GameMessage({required this.hostId, required this.people});

  final String hostId;
  final List<Person> people;
}

final class LobbyMessage extends GameMessage {
  const LobbyMessage({
    required this.code,
    required super.hostId,
    required super.people,
  });

  final String code;
}

final class TurnMessage extends GameMessage {
  const TurnMessage({
    required this.version,
    required this.phase,
    required this.match,
    required this.after,
    required this.token,
    required this.die,
    required this.wait,
    required this.timeLeft,
    required this.isBotPlaying,
    required super.hostId,
    required super.people,
  });

  final int version;
  final TurnPhase phase;
  final LudoMatch match;
  final LudoMatch? after;
  final int? token;
  final int? die;
  // What is left of this step, or null while it waits for a tap.
  final Duration? wait;
  // What is left of the time for that tap.
  final Duration? timeLeft;
  final bool isBotPlaying;
}

// An action the server could not do.
final class ErrorMessage extends ServerMessage {
  const ErrorMessage(this.code);

  final String code;
}
