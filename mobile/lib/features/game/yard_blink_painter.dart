import 'package:ludo/core/board_places.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:material_ui/material_ui.dart';

// Darkens the colored ring of a yard, around its white square.
class YardBlinkPainter extends CustomPainter {
  const YardBlinkPainter(this.strength);

  // How dark, from 0 to 1.
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    const yard = Rect.fromLTWH(0, 0, 6, 6);
    canvas
      ..scale(size.width / yard.width)
      ..drawDRRect(
        RRect.fromRectAndRadius(yard, Radius.zero),
        yardTile(yard),
        Paint()..color = boardBorder.withValues(alpha: strength),
      );
  }

  // coverage:ignore-start
  @override
  bool shouldRepaint(YardBlinkPainter oldDelegate) =>
      oldDelegate.strength != strength;
  // coverage:ignore-end
}
