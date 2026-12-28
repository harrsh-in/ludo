import 'package:ludo/engine/seat_color.dart';

// One person of an online game, as the server tells it.
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.color,
    required this.isOnline,
  });

  factory Person.fromJson(Object? json) {
    if (json case {
      'playerId': final String id,
      'name': final String name,
      'color': final String? color,
      'isOnline': final bool isOnline,
    }) {
      return Person(
        id: id,
        name: name,
        color: color == null
            ? null
            : SeatColor.values.firstWhere((other) => other.code == color),
        isOnline: isOnline,
      );
    }
    throw const FormatException('not a person');
  }

  final String id;
  final String name;
  // Null until picked.
  final SeatColor? color;
  final bool isOnline;
}
