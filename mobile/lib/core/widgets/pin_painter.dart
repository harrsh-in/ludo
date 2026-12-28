import 'dart:math';

import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The room a pin takes, in board squares around the middle of the square it stands on. It rises over the square above.
const pinBox = Rect.fromLTRB(-0.45, -1.1, 0.45, 0.45);
// The pin without the ring it stands on.
const loosePinBox = Rect.fromLTRB(-0.45, -1.1, 0.45, 0.12);

const _tip = Offset(0, 0.08);
const _head = Offset(0, -0.66);

// A token as a map pin: a white drop with a head in the color of its seat, standing on a ring.
class PinPainter extends CustomPainter {
  const PinPainter(this.color, {this.hasRing = true});

  final SeatColor color;
  final bool hasRing;

  @override
  void paint(Canvas canvas, Size size) {
    final box = hasRing ? pinBox : loosePinBox;
    final unit = size.width / box.width;
    final paint = color.paint;
    final shade = Color.lerp(paint, boardBorder, 0.6) ?? boardBorder;
    Paint line(double width, [Color ink = boardBorder]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = ink;
    canvas
      ..scale(unit)
      ..translate(-box.left, -box.top);
    if (hasRing) {
      canvas
        ..drawCircle(Offset.zero, 0.36, Paint()..color = paint)
        ..drawCircle(Offset.zero, 0.36, line(0.04))
        ..drawCircle(Offset.zero, 0.24, line(0.11, shade));
    }
    final drop = Path()
      ..arcTo(
        Rect.fromCircle(center: _head, radius: 0.42),
        pi * 0.8,
        pi * 1.4,
        true,
      )
      ..lineTo(_tip.dx, _tip.dy)
      ..close();
    canvas
      ..drawPath(
        drop.shift(const Offset(0.05, 0.05)),
        Paint()..color = boardBorder.withValues(alpha: 0.3),
      )
      ..drawPath(drop, Paint()..color = boardSurface)
      ..drawPath(drop, line(0.05))
      ..drawCircle(_head, 0.28, Paint()..color = paint)
      ..drawCircle(_head, 0.28, line(0.04, shade));
  }

  // coverage:ignore-start
  @override
  bool shouldRepaint(PinPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.hasRing != hasRing;
  // coverage:ignore-end
}
