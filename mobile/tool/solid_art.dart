// The 3D art of the app icon and the Play Store images: a die seen from an angle, and the board as a thick slab with that die on it.
import 'dart:math';

import 'package:ludo/core/die_throw.dart';
import 'package:ludo/core/shade.dart';
import 'package:ludo/core/widgets/board_frame.dart';
import 'package:ludo/core/widgets/board_painter.dart';
import 'package:ludo/core/widgets/die_painter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

// The die is painted this big and then scaled, as the perspective of DiePainter depends on the size.
const _dieSize = 240.0;

// A die of side [edge] around [center] with [value] on top, turned in the picture by [roll]. Seen corner first and from above, so both sides get the same room for their pips. It casts no shadow (user choice).
void paintSolidDie(
  Canvas canvas, {
  required Offset center,
  required double edge,
  required int value,
  double roll = 0,
}) {
  final turn = Matrix4.rotationZ(roll)
    ..rotateX(-0.8)
    ..rotateZ(pi / 4)
    ..multiply(DieThrow.still(value).at(0).turn);
  canvas
    ..save()
    ..translate(center.dx, center.dy)
    ..scale(edge / _dieSize)
    ..translate(-_dieSize / 2, -_dieSize / 2);
  DiePainter(
    die: DieThrow.posed(turn),
    progress: const AlwaysStoppedAnimation(1),
  ).paint(canvas, const Size.square(_dieSize));
  canvas.restore();
}

// The scene is laid out on a square of this side, and scaled to the size asked for.
const _scene = 300.0;
const _board = 208.0;
const _frame = 10.0;
const _thickness = 20;
const _boardTilt = 0.85;
const _dieEdge = 98.0;

// The board lying back as a thick slab, with a die showing six standing on it.
class BoardScene extends CustomPainter {
  const BoardScene();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.shortestSide / _scene);
    // Board points, with the middle of the face at 0,0 and z going down into the slab, to scene points.
    final lying = Matrix4.translationValues(_scene / 2, _scene * 0.51, 0)
      ..multiply(
        Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateX(-_boardTilt),
      );
    final slab = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset.zero, radius: _board / 2 + _frame),
      const Radius.circular(22),
    );

    void onPlane(double depth, VoidCallback draw) {
      canvas
        ..save()
        ..transform((lying.clone()..translateByDouble(0, 0, depth, 1)).storage);
      draw();
      canvas.restore();
    }

    onPlane(
      _thickness * 2,
      () => canvas.drawRRect(
        slab,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      ),
    );
    // The side of the slab, as layers from the bottom up.
    for (var depth = _thickness; depth > 0; depth--) {
      onPlane(
        depth.toDouble(),
        () => canvas.drawRRect(
          slab,
          Paint()
            ..color = boardFrameColor.shaded(depth == _thickness ? 0.45 : 0.28),
        ),
      );
    }
    onPlane(0, () {
      canvas
        ..drawRRect(slab, Paint()..color = boardFrameColor)
        ..save()
        ..translate(-_board / 2, -_board / 2);
      const BoardPainter().paint(canvas, const Size.square(_board));
      canvas.restore();
    });

    final middle = lying.perspectiveTransform(Vector3(0, 0, -_dieEdge / 2));
    paintSolidDie(
      canvas,
      center: Offset(middle.x, middle.y),
      edge: _dieEdge,
      value: 6,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BoardScene oldDelegate) => false;
}

// The deep blue behind the icon, lighter where the board is.
void paintIconBackground(Canvas canvas, Rect rect, Color color) =>
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [color.shaded(0.2), color.shaded(0.68)],
          radius: 0.6,
        ).createShader(rect),
    );
