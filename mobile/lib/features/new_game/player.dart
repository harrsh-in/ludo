import 'package:ludo/engine/seat_color.dart';

// One player of the game being set up.
class Player {
  const Player({
    required this.defaultName,
    required this.name,
    this.botName = '',
    this.isBot = false,
    this.color,
  });

  // Used when the name is left blank.
  final String defaultName;
  final String name;
  final String botName;
  final bool isBot;
  // What a person picked. A bot holds none: see NewGame.colorOf.
  final SeatColor? color;

  Player copyWith({required SeatColor? color, String? name, bool? isBot}) =>
      Player(
        defaultName: defaultName,
        name: name ?? this.name,
        botName: botName,
        isBot: isBot ?? this.isBot,
        color: color,
      );
}
