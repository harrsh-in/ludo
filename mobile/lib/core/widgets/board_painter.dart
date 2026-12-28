import 'dart:math';

import 'package:ludo/core/board_places.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/shade.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The star of a safe square.
const safeStar = StarBorder(innerRadiusRatio: 0.45);
const _middle = boardSquares / 2;
// How much each side of the low pyramid in the center is lit and shaded, from the left one clockwise.
const _sides = [(0.05, 0.0), (0.12, 0.0), (0.0, 0.04), (0.0, 0.09)];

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
      final color = seatColor.paint;
      final fill = Paint()..color = color;
      final turn = seatColor.index * pi / 2;
      // Down the screen, seen from the turned quarter, as the light comes from above.
      final down = Offset.fromDirection(pi / 2 - turn);
      final (lit, shade) = _sides[seatColor.index];
      const yard = Rect.fromLTWH(0, 0, 6, 6);
      final inner = yardTile(yard);
      final triangle = Path()
        ..moveTo(6, 6)
        ..lineTo(_middle, _middle)
        ..lineTo(6, 9)
        ..close();
      canvas
        ..save()
        ..translate(_middle, _middle)
        ..rotate(turn)
        ..translate(-_middle, -_middle)
        // The yard, with its white square lying on it like a thin tile.
        ..drawRect(yard, fill)
        ..drawRRect(inner.shift(down * 0.08), Paint()..color = color.lip)
        ..drawRRect(inner, Paint()..color = boardSurface)
        // Start cell, home column and the triangle of the center.
        ..drawRect(const Rect.fromLTWH(1, 6, 1, 1), fill)
        ..drawRect(const Rect.fromLTWH(1, 7, 5, 1), fill)
        ..drawPath(triangle, Paint()..color = color.lit(lit).shaded(shade));
      for (final well in yardWells) {
        // A sunk well: the dark of the hole shows along its upper edge.
        canvas
          ..drawCircle(well, 0.47, Paint()..color = color.lip)
          ..drawCircle(well + down * 0.03, 0.44, fill);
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
        final star = safeStar.getOuterPath(
          Rect.fromCircle(center: sharedPlace(starSteps), radius: 0.45),
        );
        canvas
          ..drawRect(yard, line)
          ..drawRRect(inner, line)
          ..drawPath(triangle, line)
          ..drawPath(
            arrow,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.11
              ..color = color,
          )
          ..drawPath(star, Paint()..color = diceBevel)
          ..drawPath(star, line);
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
