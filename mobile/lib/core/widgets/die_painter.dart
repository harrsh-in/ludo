import 'dart:math';

import 'package:ludo/core/die_throw.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/board.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

// How fast far things shrink: the eye is 1 / this away.
const _perspective = 0.001;
// From the top left, and from the side of the player.
final _light = Vector3(-0.35, -0.45, -0.82)..normalize();
// How round the edges are, in halves of a face.
const _round = 0.44;
// The thin dark line around the die.
const _outline = 0.75;

// The die at one moment of a throw: a cube with round edges, lit from the top left, that grows as it rises. It is seen straight from above, so at rest only its top face shows, over a shadow that fades as it rises. An [angled] one is seen corner first and casts no shadow.
class DiePainter extends CustomPainter {
  const DiePainter({
    required this.die,
    required this.progress,
    this.angled = false,
  }) : super(repaint: progress);

  final DieThrow die;
  final Animation<double> progress;
  final bool angled;

  // Only the script of the store images turns it off (user choice).
  static bool castsShadow = true;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.shortestSide;
    final half = edge / 2;
    final (turn: thrown, :lift) = die.at(progress.value);
    final turn = angled ? cornerView().multiplied(thrown) : thrown;
    final spread = 1 + lift / 2;
    canvas.translate(size.width / 2, size.height / 2);
    if (castsShadow && !angled) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(lift * half * 0.25, half * (0.75 + lift * 0.3)),
          width: edge * 0.95 * spread,
          height: edge * 0.55 * spread,
        ),
        Paint()
          ..color = boardBorder.withValues(alpha: 0.4 / spread)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            half * (0.12 + lift * 0.2),
          ),
      );
    }
    canvas.scale(1 + lift / 6);

    // The faces turned to the viewer, never more than three.
    final faces = <(int, Matrix4, double, double)>[];
    for (var value = 1; value <= dieSides; value++) {
      final solid = turn.multiplied(faceOf(value));
      final normal = solid.rotated3(Vector3(0, 0, -1));
      // With perspective, a face seen edge on is already out of sight.
      if (normal.z >= -half * _perspective) continue;
      final placed = Matrix4.identity()
        ..setEntry(3, 2, _perspective)
        ..multiply(solid)
        ..translateByDouble(0, 0, -half, 1);
      final light = normal.dot(_light).clamp(0, 1).toDouble();
      faces.add((value, placed, light, min(1, -normal.z)));
    }

    // The body first: the faces of a smaller cube inside, drawn with a wide round line. This rounds the edges and leaves no hole where three faces meet.
    final round = half * _round;
    final inner = half - round;
    final bodies = [
      for (final (_, placed, _, _) in faces)
        Path()..addPolygon([
          for (final corner in [
            Offset(-inner, -inner),
            Offset(inner, -inner),
            Offset(inner, inner),
            Offset(-inner, inner),
          ])
            _project(placed, corner, round),
        ], true),
    ];
    final line = Paint()
      ..color = boardBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * (round + _outline)
      ..strokeJoin = StrokeJoin.round;
    for (final body in bodies) {
      canvas.drawPath(body, line);
    }
    final side = Paint()..color = _shade(boardSurface, 0.4);
    for (final body in bodies) {
      canvas
        ..drawPath(body, side..style = PaintingStyle.fill)
        ..drawPath(
          body,
          side
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * round
            ..strokeJoin = StrokeJoin.round,
        );
    }

    for (final (value, placed, light, facing) in faces) {
      // A face pulls in as it turns away, or it would stick out past the round edge.
      final reach = (1 - sqrt(1 - facing * facing)) / facing;
      final flatHalf = inner + round * reach;
      final flat = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: Offset.zero, radius: flatHalf * 0.98),
            Radius.circular(round),
          ),
        );
      canvas
        ..drawPath(
          flat.transform(placed.storage),
          Paint()..color = _shade(boardSurface, light),
        )
        ..save()
        ..transform(placed.storage);
      // The pips pull in with their face, or the outer ones are cut off.
      _drawPips(canvas, value, flatHalf);
      canvas.restore();
    }
  }

  Offset _project(Matrix4 placed, Offset corner, double depth) {
    final point = placed.perspectiveTransform(
      Vector3(corner.dx, corner.dy, depth),
    );
    return Offset(point.x, point.y);
  }

  Color _shade(Color color, double light) =>
      Color.lerp(color, boardBorder, 0.3 * (1 - light)) ?? color;

  void _drawPips(Canvas canvas, int value, double half) {
    // In halves of a face.
    final pips = [
      if (value.isOdd) Offset.zero,
      if (value > 1) ...const [Offset(-1, -1), Offset(1, 1)],
      if (value > 3) ...const [Offset(1, -1), Offset(-1, 1)],
      if (value == 6) ...const [Offset(-1, 0), Offset(1, 0)],
    ];
    final ink = Paint()..color = dicePip;
    // The 1 has one big pip, like the dice of India.
    final radius = half * (value == 1 ? 0.24 : 0.16);
    for (final pip in pips) {
      canvas.drawCircle(pip * half * 0.5, radius, ink);
    }
  }

  // coverage:ignore-start
  @override
  bool shouldRepaint(DiePainter oldDelegate) => oldDelegate.die != die;
  // coverage:ignore-end
}
