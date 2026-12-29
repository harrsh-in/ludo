// The custom art of the Play Store images: a backdrop made of what the board is made of, and the poster that frames a screenshot.
import 'dart:math';
import 'dart:ui' as ui;

import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/board_painter.dart';
import 'package:ludo/core/widgets/pin_painter.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

import 'solid_art.dart';

// The poster is drawn at this size and scaled up to the file.
const posterSize = Size(360, 640);
// Where the screenshot sits on it, 9:16 like the screens.
const _screenPlace = Rect.fromLTWH(47.25, 146, 265.5, 472);
const _cell = 40.0;

// What reads on [color]: yellow takes dark ink (docs/LUDO_UI_SPEC.md section 2).
Color inkOn(SeatColor color) =>
    color == SeatColor.yellow ? dicePip : boardSurface;

// A field of one seat color, blue as the accent, with faint safe stars, crossed by an arm of the board's track through [track] at [angle].
class StoreBackdrop extends CustomPainter {
  const StoreBackdrop(this.color, {required this.track, required this.angle});

  final SeatColor color;
  final Offset track;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(
        Offset.zero & size,
        Paint()
          ..color = color == SeatColor.blue
              ? AppColors.light.highlight
              : color.paint,
      );
    final faint = Paint()..color = inkOn(color).withValues(alpha: 0.14);
    const gap = 68.0;
    for (var row = 0; row * gap < size.height; row++) {
      for (var x = row.isEven ? 18.0 : 52.0; x < size.width; x += gap) {
        _drawStar(canvas, Offset(x, 16 + row * gap), 11, faint);
      }
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = boardBorder;
    // The next seat's color fills the home column of the arm.
    final next = SeatColor.values[(color.index + 1) % SeatColor.values.length];
    canvas
      ..translate(track.dx, track.dy)
      ..rotate(angle);
    for (var column = -8; column < 8; column++) {
      for (var row = 0; row < 3; row++) {
        final square = Rect.fromLTWH(
          column * _cell,
          (row - 1.5) * _cell,
          _cell,
          _cell,
        );
        canvas
          ..drawRect(
            square,
            Paint()..color = row == 1 ? next.paint : boardSurface,
          )
          ..drawRect(square, line);
        // A safe square on each side of the arm.
        if ((column, row) case (-4, 0) || (3, 2)) {
          _drawStar(canvas, square.center, 14, Paint()..color = starGrey);
        }
      }
    }
    canvas.restore();
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) =>
      canvas.drawPath(
        safeStar.getOuterPath(Rect.fromCircle(center: center, radius: radius)),
        paint,
      );

  @override
  bool shouldRepaint(StoreBackdrop oldDelegate) => oldDelegate.color != color;
}

// [painter] with its top left at [place], turned by [angle] about its middle.
void _paintAt(
  Canvas canvas,
  CustomPainter painter,
  Rect place, [
  double angle = 0,
]) {
  canvas
    ..save()
    ..translate(place.center.dx, place.center.dy)
    ..rotate(angle)
    ..translate(-place.width / 2, -place.height / 2);
  painter.paint(canvas, place.size);
  canvas.restore();
}

// [screen] framed on the backdrop of [color] under its [headline], with two dice, one showing [face], and two pins, at [ratio] times the poster's size.
Future<ui.Image> drawPoster({
  required ui.Image screen,
  required String headline,
  required SeatColor color,
  required int face,
  required double ratio,
}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(ratio);
  StoreBackdrop(
    color,
    track: const Offset(180, 420),
    angle: -pi / 9,
  ).paint(canvas, posterSize);

  final frame = RRect.fromRectAndRadius(
    _screenPlace.inflate(6),
    const Radius.circular(26),
  );
  final text = TextPainter(
    text: TextSpan(
      text: headline,
      style: titleStyle.copyWith(
        fontSize: 34,
        height: 1.15,
        color: inkOn(color),
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: posterSize.width - 24);
  text.paint(
    canvas,
    Offset((posterSize.width - text.width) / 2, (frame.top - text.height) / 2),
  );
  text.dispose();

  canvas
    // The shadow lifts the screen off the backdrop.
    ..drawRRect(
      frame.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    )
    ..drawRRect(frame, Paint()..color = boardSurface)
    ..save()
    ..clipRRect(
      RRect.fromRectAndRadius(_screenPlace, const Radius.circular(20)),
    )
    ..drawImageRect(
      screen,
      Offset.zero & Size(screen.width.toDouble(), screen.height.toDouble()),
      _screenPlace,
      Paint()..filterQuality = FilterQuality.high,
    )
    ..restore();

  for (final (center, edge, value, roll) in [
    (const Offset(320, 138), 50.0, face, pi / 9),
    (const Offset(34, 486), 34.0, 7 - face, -pi / 7),
  ]) {
    paintSolidDie(canvas, center: center, edge: edge, value: value, roll: roll);
  }
  // Two pins of the seats that are not behind them.
  for (final (turn, place, angle) in const [
    (2, Rect.fromLTWH(8, 562, 28, 49), -pi / 16),
    (3, Rect.fromLTWH(324, 572, 28, 49), pi / 16),
  ]) {
    final pin =
        SeatColor.values[(color.index + turn) % SeatColor.values.length];
    _paintAt(canvas, PinPainter(pin), place, angle);
  }
  return recorder.endRecording().toImage(
    (posterSize.width * ratio).round(),
    (posterSize.height * ratio).round(),
  );
}
