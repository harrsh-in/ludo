import 'package:ludo/engine/board.dart';

// In turn order, clockwise from the top left corner of the board.
enum SeatColor {
  red('Red'),
  green('Green'),
  yellow('Yellow'),
  blue('Blue');

  const SeatColor(this.label);

  final String label;

  // As the saved form and the server write it.
  String get code => name.toUpperCase();

  // The shared square a token stands on after [steps], or null in the yard, the home column and Home.
  int? cellAt(int steps) => steps < 0 || steps > lastSharedSteps
      ? null
      : (index * cellsPerColor + steps) % trackLength;
}
