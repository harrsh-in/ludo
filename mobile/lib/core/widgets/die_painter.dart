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
// The thin line around the die, which shows it on a white board.
const _outline = 0.5;

// The die at one moment of a throw: an ivory cube with round edges and sunk pips, lit from the top left, that grows as it rises. It is seen straight from above, so at rest only its top face shows. An [angled] one is seen corner first. Its soft shadow falls to the right, and fades as the die rises.
class DiePainter extends CustomPainter {
  const DiePainter({
    required this.die,
    required this.progress,
    this.angled = false,
    this.held = 0,
  }) : super(repaint: progress);

  final DieThrow die;
  final Animation<double> progress;
  final bool angled;
  // How much higher than its throw the die is, in die edges.
  final double held;

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.shortestSide / 2;
    final (turn: thrown, lift: thrownLift) = die.at(progress.value);
    final lift = thrownLift + held;
    final view = angled ? cornerView() : Matrix4.identity();
    final turn = view.multiplied(thrown);
    canvas.translate(size.width / 2, size.height / 2);
    _drawShadow(canvas, view, half, lift);
    canvas.scale(1 + lift / 6);

    // The faces turned to the viewer, never more than three.
    final faces = <(int, Matrix4, Matrix4, double, double)>[];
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
      faces.add((value, solid, placed, light, min(1, -normal.z)));
    }

    // The body first: the faces of a smaller cube inside, drawn with a wide round line. This rounds the edges and leaves no hole where three faces meet.
    final round = half * _round;
    final inner = half - round;
    final bodies = [
      for (final (_, _, placed, _, _) in faces)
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
      ..color = dieShade
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * (round + _outline)
      ..strokeJoin = StrokeJoin.round;
    for (final body in bodies) {
      canvas.drawPath(body, line);
    }
    // What is drawn on the body in this layer stays inside its outline.
    final whole = Rect.fromCircle(center: Offset.zero, radius: half * 2);
    canvas.saveLayer(whole, Paint());
    final side = Paint()
      ..shader = LinearGradient(
        begin: Alignment(_light.x, _light.y),
        end: Alignment(-_light.x, -_light.y),
        colors: [_shade(1), _shade(0.5)],
      ).createShader(whole);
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

    for (final (value, solid, placed, light, facing) in faces) {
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
          // The soft rim melts the face into the round edge.
          Paint()
            ..blendMode = BlendMode.srcATop
            ..color = _shade(light)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, round * 0.25),
        )
        ..save()
        ..transform(placed.storage);
      // The pips pull in with their face, or the outer ones are cut off.
      _drawPips(canvas, value, flatHalf, solid);
      canvas.restore();
    }
    canvas.restore();
  }

  // The print of the die on the floor below it: a dark one close to it, and a wide faint one that falls to the right.
  void _drawShadow(Canvas canvas, Matrix4 view, double half, double lift) {
    final floor = Matrix4.identity()
      ..setEntry(3, 2, _perspective)
      ..multiply(view)
      ..translateByDouble(0, 0, half, 1);
    final print =
        (Path()..addRRect(
              RRect.fromRectAndRadius(
                Rect.fromCircle(center: Offset.zero, radius: half * 0.95),
                Radius.circular(half * _round),
              ),
            ))
            .transform(floor.storage);
    for (final (reach, blur, strength) in const [
      (0.08, 0.08, 0.35),
      (0.5, 0.2, 0.25),
    ]) {
      canvas.drawPath(
        print.shift(const Offset(1, 0.3) * half * (reach + lift * 0.3)),
        Paint()
          ..color = boardBorder.withValues(alpha: strength / (1 + lift))
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            half * (blur + lift * 0.2),
          ),
      );
    }
  }

  Offset _project(Matrix4 placed, Offset corner, double depth) {
    final point = placed.perspectiveTransform(
      Vector3(corner.dx, corner.dy, depth),
    );
    return Offset(point.x, point.y);
  }

  Color _shade(double light) =>
      Color.lerp(dieFace, dieShade, 0.6 * (1 - light)) ?? dieFace;

  // The pips are hollows: the side away from the light catches it. [solid] is how the face is turned.
  void _drawPips(Canvas canvas, int value, double half, Matrix4 solid) {
    // In halves of a face.
    final pips = [
      if (value.isOdd) Offset.zero,
      if (value > 1) ...const [Offset(-1, -1), Offset(1, 1)],
      if (value > 3) ...const [Offset(1, -1), Offset(-1, 1)],
      if (value == 6) ...const [Offset(-1, 0), Offset(1, 0)],
    ];
    final light = solid.transposed().rotated3(_light);
    final away = Offset(-light.x, -light.y);
    // The 1 has one big pip, like the dice of India.
    final radius = half * (value == 1 ? 0.28 : 0.21);
    for (final pip in pips) {
      final center = pip * half * 0.54;
      canvas
        ..drawCircle(
          center + away * radius * 0.2,
          radius,
          Paint()..color = boardSurface,
        )
        ..drawCircle(
          center,
          radius,
          Paint()
            ..shader = RadialGradient(
              center: Alignment(away.dx, away.dy),
              colors: [Color.lerp(dicePip, dieShade, 0.6) ?? dicePip, dicePip],
            ).createShader(Rect.fromCircle(center: center, radius: radius)),
        );
    }
  }

  // coverage:ignore-start
  @override
  bool shouldRepaint(DiePainter oldDelegate) =>
      oldDelegate.die != die || oldDelegate.held != held;
  // coverage:ignore-end
}
