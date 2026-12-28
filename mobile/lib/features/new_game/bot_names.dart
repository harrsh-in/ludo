import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/secure_rng.dart';

const botNames = [
  'Alice',
  'Arthur',
  'Chloe',
  'Ella',
  'Emma',
  'George',
  'Grace',
  'Harry',
  'Henry',
  'Jack',
  'Leo',
  'Lucy',
  'Oliver',
  'Oscar',
  'Ruby',
  'Sophie',
];

// A name for every seat besides the player's, all different and none of them the player's own.
List<String> pickBotNames(String playerName) => SecureGameRng.shuffled(
  botNames.where((name) => name.toLowerCase() != playerName.toLowerCase()),
).take(SeatColor.values.length - 1).toList();
