import 'dart:math';

import 'package:ludo/core/board_places.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

const _star = StarBorder(innerRadiusRatio: 0.45);
const _middle = boardSquares / 2;

// The 15 x 15 board. Only the red quarter is described: each later seat is the same, turned a quarter clockwise. [detailed] adds what only the big board has room for.
class BoardPainter extends CustomPainter {
  const BoardPainter({this.detailed = false});

  final bool detailed;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / boardSquares;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (detailed ? outlineWidth : hairlineWidth) / cell
      ..color = boardBorder;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = boardSurface)
      ..scale(cell);
    for (final seatColor in SeatColor.values) {
      final fill = Paint()..color = seatColor.paint;
      const yard = Rect.fromLTWH(0, 0, 6, 6);
      const inner = Rect.fromLTWH(1, 1, 4, 4);
      final triangle = Path()
        ..moveTo(6, 6)
        ..lineTo(_middle, _middle)
        ..lineTo(6, 9)
        ..close();
      canvas
        ..save()
        ..translate(_middle, _middle)
        ..rotate(seatColor.index * pi / 2)
        ..translate(-_middle, -_middle)
        // Yard, start cell, home column and the triangle of the center.
        ..drawRect(yard, fill)
        ..drawRect(inner, Paint()..color = boardSurface)
        ..drawRect(const Rect.fromLTWH(1, 6, 1, 1), fill)
        ..drawRect(const Rect.fromLTWH(1, 7, 5, 1), fill)
        ..drawPath(triangle, fill);
      for (final well in yardWells) {
        canvas.drawCircle(well, 0.47, fill);
        if (detailed) canvas.drawCircle(well, 0.47, line);
      }
      for (var column = 0.0; column < 6; column++) {
        for (var row = 6.0; row < 9; row++) {
          canvas.drawRect(Rect.fromLTWH(column, row, 1, 1), line);
        }
      }
      if (detailed) {
        // The arrow on the square where this color turns into its home column.
        final arrow = Path()
          ..moveTo(0.2, 7.5)
          ..lineTo(0.8, 7.5)
          ..moveTo(0.55, 7.25)
          ..lineTo(0.8, 7.5)
          ..lineTo(0.55, 7.75);
        canvas
          ..drawRect(yard, line)
          ..drawRect(inner, line)
          ..drawPath(triangle, line)
          ..drawPath(
            arrow,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.11
              ..color = seatColor.paint,
          )
          ..drawPath(
            _star.getOuterPath(
              Rect.fromCircle(center: sharedPlace(starSteps), radius: 0.45),
            ),
            line,
          );
      }
      canvas.restore();
    }
    canvas.drawRect(Offset.zero & const Size.square(boardSquares + 0.0), line);
  }

  // coverage:ignore-start
  @override
  bool shouldRepaint(BoardPainter oldDelegate) =>
      oldDelegate.detailed != detailed;
  // coverage:ignore-end
}
