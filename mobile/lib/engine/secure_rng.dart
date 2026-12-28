import 'dart:math';

import 'package:ludo/engine/board.dart';

// The one source of randomness in the game (docs/LUDO_RULES.md section 3).
class SecureGameRng {
  static final _random = Random.secure();

  static List<T> shuffled<T>(Iterable<T> items) =>
      List.of(items)..shuffle(_random);

  static int rollDice() => _random.nextInt(dieSides) + 1;

  // Every item has the same chance, wherever it is in the list: it is mixed first and then picked from (rules section 8).
  static T pickOne<T>(Iterable<T> items) {
    final mixed = shuffled(items);
    return mixed[_random.nextInt(mixed.length)];
  }
}
