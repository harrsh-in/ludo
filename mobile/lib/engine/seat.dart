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
