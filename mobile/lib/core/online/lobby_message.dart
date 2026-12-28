part of 'server_message.dart';

final class LobbyMessage extends GameMessage {
  const LobbyMessage({
    required this.code,
    required super.hostId,
    required super.people,
  });

  final String code;
}
