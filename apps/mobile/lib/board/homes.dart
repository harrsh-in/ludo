// Colours and shapes from docs/design/system.md. Every home pairs its colour with a shape, so pieces and homes stay identifiable without colour.

import 'dart:math' as math;
import 'dart:ui';

/// Shape that marks a home and its pieces.
enum HomeShape { circle, triangle, diamond, square }

/// Look of one seat's home and pieces.
class HomeStyle {
  const HomeStyle({required this.name, required this.colour, required this.shape, required this.label});

  /// English colour name. Localized in M3-05.
  final String name;
  final Color colour;
  final HomeShape shape;

  /// Colour for text and marks drawn on [colour]: dark ink on yellow, white on the dark homes.
  final Color label;
}

/// The board is a white card on an indigo cloth. Everything a player touches is card; text off the card sits on the cloth.
abstract final class BoardColours {
  /// Indigo cloth around the board.
  static const Color cloth = Color(0xFF253461);

  /// Card: the board, buttons and dice.
  static const Color surface = Color(0xFFFFFFFF);

  /// Text and lines on card.
  static const Color ink = Color(0xFF18232E);

  /// Secondary text on the cloth.
  static const Color thread = Color(0xFFC9D0E6);
  static const Color line = Color(0x5918232E);
}

/// Styles for seats 0–3, in clockwise seat order.
const List<HomeStyle> homeStyles = [
  HomeStyle(name: 'Red', colour: Color(0xFFB42332), shape: HomeShape.circle, label: BoardColours.surface),
  HomeStyle(name: 'Green', colour: Color(0xFF176747), shape: HomeShape.triangle, label: BoardColours.surface),
  HomeStyle(name: 'Yellow', colour: Color(0xFFF2BC37), shape: HomeShape.diamond, label: BoardColours.ink),
  HomeStyle(name: 'Blue', colour: Color(0xFF205ABD), shape: HomeShape.square, label: BoardColours.surface),
];

/// Outline of [shape] filling [rect].
Path shapePath(HomeShape shape, Rect rect) => switch (shape) {
  HomeShape.circle => Path()..addOval(rect),
  HomeShape.square => Path()..addRect(rect.deflate(rect.width * 0.06)),
  HomeShape.diamond =>
    Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right, rect.center.dy)
      ..lineTo(rect.center.dx, rect.bottom)
      ..lineTo(rect.left, rect.center.dy)
      ..close(),
  HomeShape.triangle =>
    Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right, rect.bottom - rect.height * 0.04)
      ..lineTo(rect.left, rect.bottom - rect.height * 0.04)
      ..close(),
};

/// Five-pointed star filling [rect], for the star safe squares.
Path starPath(Rect rect) {
  final path = Path();
  final outer = rect.shortestSide / 2;
  final inner = outer * 0.45;
  for (var i = 0; i < 10; i++) {
    final radius = i.isEven ? outer : inner;
    final angle = -math.pi / 2 + i * math.pi / 5;
    final point = rect.center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  return path..close();
}
