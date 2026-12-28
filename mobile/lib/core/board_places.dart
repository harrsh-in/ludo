import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// Places on the board, in squares from its top left corner. Only the red quarter is described: each later color is the same, turned a quarter clockwise.
const boardSquares = 15;

const yardWells = [Offset(2, 2), Offset(4, 2), Offset(2, 4), Offset(4, 4)];

const _center = Offset(boardSquares / 2, boardSquares / 2);

// The shared squares from red's start up to that of green.
const _quarter = [
  Offset(1.5, 6.5),
  Offset(2.5, 6.5),
  Offset(3.5, 6.5),
  Offset(4.5, 6.5),
  Offset(5.5, 6.5),
  Offset(6.5, 5.5),
  Offset(6.5, 4.5),
  Offset(6.5, 3.5),
  Offset(6.5, 2.5),
  Offset(6.5, 1.5),
  Offset(6.5, 0.5),
  Offset(7.5, 0.5),
  Offset(8.5, 0.5),
];

Offset _turned(Offset place, int quarters) {
  var fromCenter = place - _center;
  for (var turn = 0; turn < quarters; turn++) {
    fromCenter = Offset(-fromCenter.dy, fromCenter.dx);
  }
  return _center + fromCenter;
}

// The 6 x 6 corner of a color.
Rect yardRect(SeatColor color) => Rect.fromCenter(
  center: _turned(const Offset(3, 3), color.index),
  width: 6,
  height: 6,
);

// The white square lying on a yard, one board square in from its edges.
RRect yardTile(Rect yard) =>
    RRect.fromRectAndRadius(yard.deflate(1), const Radius.circular(0.6));

// The middle of a shared square.
Offset sharedPlace(int cell) =>
    _turned(_quarter[cell % cellsPerColor], cell ~/ cellsPerColor);

// Where a token stands after [steps]. In the yard each of the four has its own well.
Offset tokenPlace(SeatColor color, int token, int steps) {
  if (color.cellAt(steps) case final cell?) return sharedPlace(cell);
  final redPlace = switch (steps) {
    yardSteps => yardWells[token],
    homeSteps => const Offset(6.5, 7.5),
    _ => Offset(steps - lastSharedSteps + 0.5, 7.5),
  };
  return _turned(redPlace, color.index);
}
