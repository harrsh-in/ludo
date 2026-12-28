import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';

void main() {
  test('each color starts and turns Home on its own squares', () {
    expect(SeatColor.values.map((color) => color.cellAt(0)), [0, 13, 26, 39]);
    expect(SeatColor.values.map((color) => color.cellAt(lastSharedSteps)), [
      50,
      11,
      24,
      37,
    ]);
  });

  test('the yard, the home column and Home are on no shared square', () {
    for (final steps in [yardSteps, 51, homeSteps]) {
      expect(SeatColor.blue.cellAt(steps), isNull);
    }
  });

  test('start and star squares are safe', () {
    expect(
      [for (var cell = 0; cell < trackLength; cell++) cell].where(isSafeCell),
      [0, 8, 13, 21, 26, 34, 39, 47],
    );
  });
}
