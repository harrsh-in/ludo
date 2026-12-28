part of 'server_message.dart';

// The state of a game, in the lobby or in play.
sealed class GameMessage extends ServerMessage {
  const GameMessage({required this.hostId, required this.people});

  final String hostId;
  final List<Person> people;
}
