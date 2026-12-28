import 'dart:convert';

import 'package:ludo/core/online/person.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/turn_phase.dart';

part 'error_message.dart';
part 'game_message.dart';
part 'lobby_message.dart';
part 'turn_message.dart';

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
