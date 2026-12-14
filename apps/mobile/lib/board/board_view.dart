// Square Ludo board drawn from a GameState. The board paints its squares once and lays each token out as its own widget, so later tasks can highlight, label and tap individual pieces.

import 'package:flutter/widgets.dart';

import '../rules/engine.dart';
import 'geometry.dart';
import 'homes.dart';

/// The board as the largest square that fits its constraints. Under unbounded height it takes the full width.
///
/// The board is turned so [viewSeat]'s home sits bottom-left, nearest the player's thumb and the action region. Only the drawing turns; the game state is unchanged.
///
/// Tokens of the seat to move listed in [choices] are ringed and drawn on top. Tapping one calls [onChoose] with its token index. Board taps are a convenience only; the action region is the accessible path, so they add no semantics.
class LudoBoard extends StatelessWidget {
  const LudoBoard({super.key, required this.state, this.viewSeat = 0, this.choices = const {}, this.onChoose});

  final GameState state;

  /// Seat of the player holding this device.
  final int viewSeat;

  /// Token indexes of the seat to move that can move now.
  final Set<int> choices;
  final ValueChanged<int>? onChoose;

  bool _isChoice(PlacedToken placed) => placed.seat == state.turn && choices.contains(placed.token);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cell = constraints.maxWidth / boardCells;
          final turns = viewTurns(viewSeat);
          final placed = [for (final token in placeTokens(state)) (seat: token.seat, token: token.token, box: turnSpot(token.box, turns))];
          // Choices last, so they paint above any piece they share a square with.
          final ordered = [...placed.where((p) => !_isChoice(p)), ...placed.where(_isChoice)];
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: BoardPainter(turns: turns)),
              ),
              for (final token in ordered)
                Positioned(
                  key: ValueKey('token-${token.seat}-${token.token}'),
                  left: (token.box.x - token.box.size / 2) * cell,
                  top: (token.box.y - token.box.size / 2) * cell,
                  width: token.box.size * cell,
                  height: token.box.size * cell,
                  child: _isChoice(token) ? _choice(token, cell) : _piece(token, cell),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _piece(PlacedToken token, double cell) => Padding(
    padding: EdgeInsets.all(token.box.size * cell * 0.08),
    child: TokenPiece(seat: token.seat, token: token.token),
  );

  Widget _choice(PlacedToken token, double cell) {
    final side = token.box.size * cell;
    return GestureDetector(
      key: ValueKey('choice-${token.token}'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onChoose == null ? null : () => onChoose!(token.token),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: BoardColours.surface,
          border: Border.all(color: BoardColours.ink, width: (side * 0.1).clamp(1.5, 3)),
        ),
        child: Padding(
          padding: EdgeInsets.all(side * 0.16),
          child: TokenPiece(seat: token.seat, token: token.token),
        ),
      ),
    );
  }
}

/// One piece: its home's shape in its home's colour, numbered 1–4.
class TokenPiece extends StatelessWidget {
  const TokenPiece({super.key, required this.seat, required this.token});

  final int seat;
  final int token;

  HomeStyle get style => homeStyles[seat];

  /// Number shown on the piece.
  String get number => '${token + 1}';

  @override
  Widget build(BuildContext context) {
    final style = this.style;
    return CustomPaint(
      painter: _PiecePainter(style),
      child: Align(
        // A triangle's visual centre sits low.
        alignment: style.shape == HomeShape.triangle ? const Alignment(0, 0.4) : Alignment.center,
        child: FractionallySizedBox(
          widthFactor: 0.5,
          heightFactor: 0.5,
          child: FittedBox(
            child: Text(
              number,
              style: TextStyle(color: style.label, fontWeight: FontWeight.w700, height: 1),
            ),
          ),
        ),
      ),
    );
  }
}

class _PiecePainter extends CustomPainter {
  const _PiecePainter(this.style);

  final HomeStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = shapePath(style.shape, rect.deflate(size.shortestSide * 0.06));
    final width = size.shortestSide;
    // A white halo outside a dark outline keeps the piece visible on any square, including its own colour.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 0.14
        ..strokeJoin = StrokeJoin.round
        ..color = BoardColours.surface,
    );
    canvas.drawPath(path, Paint()..color = style.colour);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 0.05
        ..strokeJoin = StrokeJoin.round
        ..color = BoardColours.ink,
    );
  }

  @override
  bool shouldRepaint(_PiecePainter oldDelegate) => oldDelegate.style != style;
}

/// Static board: yards, track, start and star squares, home columns and the centre.
class BoardPainter extends CustomPainter {
  const BoardPainter({this.turns = 0});

  /// Quarter turns clockwise, from [viewTurns].
  final int turns;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / boardCells;
    Rect cellRect(Cell value) {
      final turned = turnCell(value, turns);
      return Rect.fromLTWH(turned.col * cell, turned.row * cell, cell, cell);
    }

    Offset point(({double x, double y}) value) {
      final turned = turnPoint(value, turns);
      return Offset(turned.x * cell, turned.y * cell);
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (cell * 0.04).clamp(0.5, 1.5)
      ..color = BoardColours.line;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (cell * 0.06).clamp(1, 2)
      ..color = BoardColours.ink;

    canvas.drawRect(Offset.zero & size, Paint()..color = BoardColours.surface);

    for (var seat = 0; seat < Board.seats; seat++) {
      final style = homeStyles[seat];
      // The board is symmetric, so a seat's yard turned lands on another seat's yard.
      final origin = yardOrigin(seat + turns);
      final yard = Rect.fromLTWH(origin.col * cell, origin.row * cell, cell * 6, cell * 6);
      canvas.drawRect(yard, Paint()..color = style.colour);
      final inner = yard.deflate(cell);
      canvas.drawRect(inner, Paint()..color = BoardColours.surface);
      canvas.drawRect(inner, ink);
      for (var token = 0; token < Board.tokensPerSeat; token++) {
        final spot = tokenSpot(seat, token, Board.yard);
        final rect = Rect.fromCenter(center: point((x: spot.x, y: spot.y)), width: spot.size * cell, height: spot.size * cell);
        canvas.drawPath(shapePath(style.shape, rect.deflate(cell * 0.1)), Paint()..color = style.colour.withValues(alpha: 0.18));
        canvas.drawPath(
          shapePath(style.shape, rect.deflate(cell * 0.1)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (cell * 0.08).clamp(1, 3)
            ..color = style.colour,
        );
      }

      for (final value in homeColumnCells(seat)) {
        canvas.drawRect(cellRect(value), Paint()..color = style.colour);
        canvas.drawRect(cellRect(value), line);
      }

      final triangle = finishTriangle(seat).map(point).toList();
      canvas.drawPath(Path()..addPolygon(triangle, true), Paint()..color = style.colour);
    }

    for (var square = 0; square < trackCells.length; square++) {
      final rect = cellRect(trackCells[square]);
      final start = Board.startSquares.indexOf(square);
      if (start >= 0) {
        final style = homeStyles[start];
        canvas.drawRect(rect, Paint()..color = style.colour);
        canvas.drawPath(shapePath(style.shape, rect.deflate(cell * 0.28)), Paint()..color = style.label);
      } else if (Board.starSquares.contains(square)) {
        canvas.drawPath(starPath(rect.deflate(cell * 0.14)), ink);
      }
      canvas.drawRect(rect, line);
    }

    canvas.drawRect(Rect.fromLTWH(6 * cell, 6 * cell, 3 * cell, 3 * cell), ink);
    canvas.drawRect(Offset.zero & size, ink);
  }

  @override
  bool shouldRepaint(BoardPainter oldDelegate) => oldDelegate.turns != turns;
}

/// The board's card: a white edge and the screen's only shadow, so the board reads as an object on the cloth and dark yards never meet the indigo.
class BoardCard extends StatelessWidget {
  const BoardCard({super.key, required this.child});

  static const double edge = 6;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BoardColours.surface,
        borderRadius: BorderRadius.all(Radius.circular(4)),
        boxShadow: [BoxShadow(color: Color(0x59000000), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Padding(padding: const EdgeInsets.all(edge), child: child),
    );
  }
}
