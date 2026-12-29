import 'package:ludo/core/online/person.dart';
import 'package:ludo/core/online/server_message.dart';

// One online game as this phone knows it, in the lobby or in play.
class Room {
  const Room({this.myId, this.game, this.isLost = false, this.error, this.end});

  final String? myId;
  // The last state the server told. Null until it did.
  final GameMessage? game;
  // The line is down, and being opened again.
  final bool isLost;
  // The last action the server could not do.
  final ErrorMessage? error;
  // Why the game has ended for this phone, or null while it has not.
  final String? end;

  List<Person> get people => game?.people ?? const [];

  Person? get me => people.where((person) => person.id == myId).firstOrNull;

  bool get isHost => me != null && game?.hostId == myId;

  Room copyWith({
    String? myId,
    GameMessage? game,
    bool? isLost,
    ErrorMessage? error,
    String? end,
  }) => Room(
    myId: myId ?? this.myId,
    game: game ?? this.game,
    isLost: isLost ?? this.isLost,
    error: error ?? this.error,
    end: end ?? this.end,
  );
}
