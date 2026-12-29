import 'package:material_ui/material_ui.dart';

// The "bot" icon of Lucide (assets/icons/LICENSE.txt), on its grid of 24. Drawn here, as Flutter reads no SVG.
const _grid = 24.0;
const _line = 2.0;
final _bot = Path()
  ..moveTo(12, 8)
  ..lineTo(12, 4)
  ..lineTo(8, 4)
  ..addRRect(RRect.fromLTRBR(4, 8, 20, 20, const Radius.circular(2)))
  ..moveTo(2, 14)
  ..lineTo(4, 14)
  ..moveTo(20, 14)
  ..lineTo(22, 14)
  ..moveTo(15, 13)
  ..lineTo(15, 15)
  ..moveTo(9, 13)
  ..lineTo(9, 15);

class BotPainter extends CustomPainter {
  const BotPainter(this.color, {this.outline});

  final Color color;
  // An edge of 1 dp around the lines, so they read on any ground.
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _grid;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..save()
      ..scale(scale);
    if (outline case final edge?) {
      canvas.drawPath(
        _bot,
        paint
          ..color = edge
          ..strokeWidth = _line + 2 / scale,
      );
    }
    canvas
      ..drawPath(
        _bot,
        paint
          ..color = color
          ..strokeWidth = _line,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(BotPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.outline != outline;
}
