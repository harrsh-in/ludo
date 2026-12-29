// The numbers of docs/LUDO_RULES.md sections 2 and 5, typed from the spec and not taken from the engine, so a wrong engine fails.
import 'package:ludo/engine/seat_color.dart';

const specFaces = [1, 2, 3, 4, 5, 6];
const specSafeCells = {0, 8, 13, 21, 26, 34, 39, 47};

int specStartCell(SeatColor color) => switch (color) {
  SeatColor.red => 0,
  SeatColor.green => 13,
  SeatColor.yellow => 26,
  SeatColor.blue => 39,
};

// The shared square of a token, or null in the yard, the home column and Home.
int? specCell(SeatColor color, int steps) =>
    steps >= 0 && steps <= 50 ? (specStartCell(color) + steps) % 52 : null;

// The steps at which [color] stands on [cell]. 51 is past its turn into the home column, so it is never there.
int specStepsAt(SeatColor color, int cell) =>
    (cell - specStartCell(color) + 52) % 52;

// Where [die] takes a token, or null when it cannot move.
int? specTarget(int steps, int die) {
  if (steps == -1) return die == 6 ? 0 : null;
  return steps + die <= 56 ? steps + die : null;
}

SeatColor specNextColor(SeatColor color) =>
    SeatColor.values[(color.index + 1) % SeatColor.values.length];
