import 'dart:math';

// The one source of randomness in the game (docs/LUDO_RULES.md section 3).
class SecureGameRng {
  static final _random = Random.secure();

  static List<T> shuffled<T>(Iterable<T> items) =>
      List.of(items)..shuffle(_random);
}
