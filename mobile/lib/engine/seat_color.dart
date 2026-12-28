// In turn order, clockwise from the top left corner of the board.
enum SeatColor {
  red('Red'),
  green('Green'),
  yellow('Yellow'),
  blue('Blue');

  const SeatColor(this.label);

  final String label;
}
