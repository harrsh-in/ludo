import 'dart:math';

import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The 15 x 15 board in small. Only the red quarter is described: each later seat is the same, turned a quarter clockwise.
class BoardMarkPainter extends CustomPainter {
  const BoardMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hairlineWidth
      ..color = boardBorder;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = boardSurface)
      ..scale(cell);
    line.strokeWidth /= cell;
    for (final seatColor in SeatColor.values) {
      final fill = Paint()..color = seatColor.paint;
      canvas
        ..save()
        ..translate(7.5, 7.5)
        ..rotate(seatColor.index * pi / 2)
        ..translate(-7.5, -7.5)
        // Yard, start cell, home column and the triangle of the center.
        ..drawRect(const Rect.fromLTWH(0, 0, 6, 6), fill)
        ..drawRect(
          const Rect.fromLTWH(1, 1, 4, 4),
          Paint()..color = boardSurface,
        )
        ..drawRect(const Rect.fromLTWH(1, 6, 1, 1), fill)
        ..drawRect(const Rect.fromLTWH(1, 7, 5, 1), fill)
        ..drawPath(
          Path()
            ..moveTo(6, 6)
            ..lineTo(7.5, 7.5)
            ..lineTo(6, 9)
            ..close(),
          fill,
        );
      for (final well in const [
        Offset(2.1, 2.1),
        Offset(3.9, 2.1),
        Offset(2.1, 3.9),
        Offset(3.9, 3.9),
      ]) {
        canvas.drawCircle(well, 0.7, fill);
      }
      for (var column = 0.0; column < 6; column++) {
        for (var row = 6.0; row < 9; row++) {
          canvas.drawRect(Rect.fromLTWH(column, row, 1, 1), line);
        }
      }
      canvas.restore();
    }
    canvas.drawRect(const Rect.fromLTWH(0, 0, 15, 15), line);
  }

  // coverage:ignore-start
  @override
  bool shouldRepaint(BoardMarkPainter oldDelegate) => false;
  // coverage:ignore-end
}
