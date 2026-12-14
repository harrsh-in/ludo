// Colours and the pawn from docs/design/system.md: a lacquered toy board on baingani felt. Every seat plays the same turned pawn in its own lacquer colour; its name in text and its corner of the board tell seats apart without colour.

import 'dart:math' as math;
import 'dart:ui';

/// Look of one seat's home and pieces.
class HomeStyle {
  const HomeStyle({required this.colour, required this.lip, required this.label});

  /// Lacquer colour of the home, its pieces and its blocks.
  final Color colour;

  /// Darker shade under a block in [colour]: its lip, and the shaded side of a pawn.
  final Color lip;

  /// Colour for text and marks drawn on [colour]: dark ink on yellow, white on the dark homes.
  final Color label;
}

/// The board is a white lacquered card on baingani felt. Everything a player presses is a lacquered block; text off the card sits on the felt.
abstract final class BoardColours {
  /// Baingani felt around the board.
  static const Color felt = Color(0xFF2D0F45);

  /// The felt lit by the lamp behind the board.
  static const Color glow = Color(0xFF4A1A6B);

  /// The felt at the screen's edges.
  static const Color night = Color(0xFF1F0A31);

  /// Card: the board, dice and white blocks.
  static const Color surface = Color(0xFFFFFFFF);

  /// Text and lines on card.
  static const Color ink = Color(0xFF1E1030);

  /// Secondary text on the felt.
  static const Color thread = Color(0xFFE2D3F2);

  /// Grid lines on the board.
  static const Color line = Color(0x401E1030);

  /// Lip under a white block.
  static const Color cardLip = Color(0xFFC9BCD8);

  /// Star safe squares.
  static const Color star = Color(0xFFEDE6F5);
}

/// Styles for seats 0–3, in clockwise seat order: red, green, yellow, blue.
const List<HomeStyle> homeStyles = [
  HomeStyle(colour: Color(0xFFE0262F), lip: Color(0xFF9E141C), label: BoardColours.surface),
  HomeStyle(colour: Color(0xFF0E8C4E), lip: Color(0xFF075A31), label: BoardColours.surface),
  HomeStyle(colour: Color(0xFFFFC21F), lip: Color(0xFFC48A00), label: BoardColours.ink),
  HomeStyle(colour: Color(0xFF2463EB), lip: Color(0xFF133E9E), label: BoardColours.surface),
];

/// The pawn's head: centre and radius as shares of the pawn's box, where the piece number sits.
const ({double x, double y, double radius}) pawnHead = (x: 0.5, y: 0.34, radius: 0.27);

/// Outline of a turned pawn standing in [rect]: a round head on a flared body over a wide base.
Path pawnPath(Rect rect) {
  final w = rect.width;
  final h = rect.height;
  Offset at(double x, double y) => Offset(rect.left + w * x, rect.top + h * y);
  final body = Path()
    ..moveTo(at(0.38, 0.56).dx, at(0.38, 0.56).dy)
    ..quadraticBezierTo(at(0.36, 0.74).dx, at(0.36, 0.74).dy, at(0.16, 0.84).dx, at(0.16, 0.84).dy)
    ..quadraticBezierTo(at(0.08, 0.89).dx, at(0.08, 0.89).dy, at(0.16, 0.94).dx, at(0.16, 0.94).dy)
    ..quadraticBezierTo(at(0.5, 1.0).dx, at(0.5, 1.0).dy, at(0.84, 0.94).dx, at(0.84, 0.94).dy)
    ..quadraticBezierTo(at(0.92, 0.89).dx, at(0.92, 0.89).dy, at(0.84, 0.84).dx, at(0.84, 0.84).dy)
    ..quadraticBezierTo(at(0.64, 0.74).dx, at(0.64, 0.74).dy, at(0.62, 0.56).dx, at(0.62, 0.56).dy)
    ..close();
  final head = Path()..addOval(Rect.fromCircle(center: at(pawnHead.x, pawnHead.y), radius: w * pawnHead.radius));
  return Path.combine(PathOperation.union, body, head);
}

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
