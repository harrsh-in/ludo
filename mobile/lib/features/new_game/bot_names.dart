import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/secure_rng.dart';

const botNames = ['Kabir', 'Rohan', 'Kiara', 'Navya'];

// A name for every seat besides the player's, all different. NewGame.nameOf swaps out one that a person has.
List<String> pickBotNames() =>
    SecureGameRng.shuffled(botNames).take(SeatColor.values.length - 1).toList();
