import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';

// One player of a match, with the steps of each token.
class Seat {
  const Seat({
    required this.color,
    required this.name,
    this.isBot = false,
    this.tokens = inYard,
    this.rank,
    this.captures = 0,
    this.sixes = 0,
  });

  // The saved form, with the names of docs/LUDO_RULES.md section 9. [color] is the one expected at this place.
  factory Seat.fromJson(Object? json, SeatColor color) {
    if (json
        case {
          'color': final String colorName,
          'type': final String type,
          'displayName': final String name,
          'rank': final int? rank,
          'captures': final int captures,
          'sixes': final int sixes,
          'tokens': [
            final int first,
            final int second,
            final int third,
            final int fourth,
          ],
        }
        when colorName == color.code) {
      final tokens = [first, second, third, fourth];
      final isOnBoard = tokens.every(
        (steps) => steps >= yardSteps && steps <= homeSteps,
      );
      // A place is taken with all tokens Home, and only then. The last place is the one left over, so it needs none.
      final isHome = tokens.every((steps) => steps == homeSteps);
      final hasRightPlace = isHome
          ? rank != null
          : rank == null || rank == SeatColor.values.length;
      if (isOnBoard && hasRightPlace) {
        return Seat(
          color: color,
          name: name,
          isBot: type == 'BOT',
          tokens: tokens,
          rank: rank,
          captures: captures,
          sixes: sixes,
        );
      }
    }
    throw const FormatException('not a seat');
  }

  static const inYard = [yardSteps, yardSteps, yardSteps, yardSteps];

  final SeatColor color;
  final String name;
  final bool isBot;
  final List<int> tokens;
  // The place taken, or null while still playing.
  final int? rank;
  // For Game Over: tokens of others sent back, and 6s rolled.
  final int captures;
  final int sixes;

  bool get isFinished => rank != null;

  Map<String, Object?> toJson() => {
    'color': color.code,
    'type': isBot ? 'BOT' : 'HUMAN',
    'displayName': name,
    'rank': rank,
    'captures': captures,
    'sixes': sixes,
    'tokens': tokens,
  };

  int countAt(int cell) =>
      tokens.where((steps) => color.cellAt(steps) == cell).length;

  Seat sentBackFrom(int cell) => copyWith(
    tokens: [
      for (final steps in tokens)
        color.cellAt(steps) == cell ? yardSteps : steps,
    ],
  );

  Seat copyWith({List<int>? tokens, int? rank, int? captures, int? sixes}) =>
      Seat(
        color: color,
        name: name,
        isBot: isBot,
        tokens: tokens ?? this.tokens,
        rank: rank ?? this.rank,
        captures: captures ?? this.captures,
        sixes: sixes ?? this.sixes,
      );
}
