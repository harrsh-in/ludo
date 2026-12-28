import 'dart:math';

import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/die_spin.dart';
import 'package:material_ui/material_ui.dart';

// The 3D die at one moment of [roll], which runs from 0 to 1. The angles slow down and never overshoot; only the size hops.
class DiePainter extends CustomPainter {
  const DiePainter({required this.spin, required this.roll})
    : super(repaint: roll);

  final DieSpin spin;
  final Animation<double> roll;

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.shortestSide / 2;
    final progress = Curves.easeOutCubic.transform(roll.value);
    final hop = sin(pi * roll.value);
    final shadowScale = 1 - hop / 4;
    final farToNear = [for (var value = 1; value <= dieSides; value++) value]
      ..sort(
        (first, second) => spin
            .depthOf(second, progress)
            .compareTo(spin.depthOf(first, progress)),
      );
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..drawOval(
        Rect.fromCenter(
          center: Offset(0, half * 1.2),
          width: half * 1.7 * shadowScale,
          height: half * 0.35 * shadowScale,
        ),
        Paint()..color = boardBorder.withValues(alpha: 0.22 * (1 - hop / 2)),
      )
      ..scale(1 + 0.22 * hop);
    for (final value in farToNear) {
      final face = Matrix4.identity()
        ..setEntry(3, 2, 0.001)
        ..multiply(spin.at(progress))
        ..multiply(faceOf(value))
        ..translateByDouble(0, 0, -half, 1);
      canvas
        ..save()
        ..transform(face.storage);
      _drawFace(canvas, value, half, spin.depthOf(value, progress));
      canvas.restore();
    }
  }

  // Faces that turn away are darker.
  void _drawFace(Canvas canvas, int value, double half, double depth) {
    final face = Rect.fromCircle(center: Offset.zero, radius: half);
    canvas
      ..drawRect(face, Paint()..color = diceBevel)
      ..drawRRect(
        RRect.fromRectAndRadius(
          face.deflate(half * 0.06),
          Radius.circular(half * 0.22),
        ),
        Paint()
          ..color =
              Color.lerp(boardSurface, diceBevel, (depth + 1) / 2) ??
              boardSurface,
      );
    // In halves of a face.
    final pips = [
      if (value.isOdd) Offset.zero,
      if (value > 1) ...const [Offset(-1, -1), Offset(1, 1)],
      if (value > 3) ...const [Offset(1, -1), Offset(-1, 1)],
      if (value == 6) ...const [Offset(-1, 0), Offset(1, 0)],
    ];
    // The 1 has one big red pip, like the dice of India.
    final isOne = value == 1;
    final ink = Paint()..color = isOne ? SeatColor.red.paint : dicePip;
    for (final pip in pips) {
      canvas.drawCircle(pip * half * 0.5, half * (isOne ? 0.24 : 0.16), ink);
    }
  }

  // coverage:ignore-start
  @override
  bool shouldRepaint(DiePainter oldDelegate) => oldDelegate.spin != spin;
  // coverage:ignore-end
}
