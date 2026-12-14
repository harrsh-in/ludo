// Square Ludo board drawn from a GameState. The board paints its squares once and lays each token out as its own widget, so later tasks can highlight, label and tap individual pieces.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../lacquer.dart';
import '../rules/engine.dart';
import 'geometry.dart';
import 'homes.dart';

/// The board as the largest square that fits its constraints. Under unbounded height it takes the full width.
///
/// The board is turned so [viewSeat]'s home sits bottom-left, nearest the player's thumb and the action region. Only the drawing turns; the game state is unchanged.
///
/// Tokens of the seat to move listed in [choices] are ringed and drawn on top, lifted a little, with a ring in their colour turning round them once every [ringTurn] (still with reduced motion). Each also shows a faint outline of its pawn and number on the square it would land on ([landingSpots]), drawn under every ringed piece, deaf to taps and silent to TalkBack, and gone once a piece moves. A tap on or near one calls [onChoose] with its token index (see [tapChoice]). Board taps are a convenience only; the action region is the accessible path, so they add no semantics.
///
/// When a new state follows a move, the moved piece hops square by square along its own path, [hopStep] per square, while every other piece stays where it was until it lands. The state itself has already changed, so the hop never holds up a turn window or the next action; a newer state ends it at once. With reduced motion the piece appears on its new square at once.
class LudoBoard extends StatefulWidget {
  const LudoBoard({super.key, required this.state, this.viewSeat = 0, this.choices = const {}, this.onChoose});

  /// Time for one hop from square to square.
  static const Duration hopStep = Duration(milliseconds: 100);

  /// Time for one full turn of the ring round a piece that can move.
  static const Duration ringTurn = Duration(milliseconds: 1800);

  final GameState state;

  /// Seat of the player holding this device.
  final int viewSeat;

  /// Token indexes of the seat to move that can move now.
  final Set<int> choices;
  final ValueChanged<int>? onChoose;

  @override
  State<LudoBoard> createState() => _LudoBoardState();
}

/// A piece hopping from [start] through [path], drawn over [before], the state before the move.
typedef _Hop = ({GameState before, int seat, int token, Spot start, List<Spot> path});

class _LudoBoardState extends State<LudoBoard> with TickerProviderStateMixin {
  late final AnimationController _hopping = AnimationController(vsync: this)..addStatusListener(_hopStatus);
  late final AnimationController _ringing = AnimationController(vsync: this, duration: LudoBoard.ringTurn);
  _Hop? _hop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRing();
  }

  /// Turns the rings only while ringed pieces show and the phone allows motion, so a board with nothing to choose is still.
  void _syncRing() {
    final turning = _hop == null && widget.choices.isNotEmpty && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (turning && !_ringing.isAnimating) {
      _ringing.repeat();
    } else if (!turning && (_ringing.isAnimating || _ringing.value != 0)) {
      _ringing.value = 0;
    }
  }

  @override
  void didUpdateWidget(LudoBoard old) {
    super.didUpdateWidget(old);
    if (!_sameState(old.state, widget.state)) {
      _hopping.stop();
      _hop = null;
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      final hop = reduceMotion ? null : _hopBetween(old.state, widget.state);
      if (hop != null) {
        _hop = hop;
        _hopping
          ..duration = LudoBoard.hopStep * hop.path.length
          ..forward(from: 0);
      }
    }
    _syncRing();
  }

  @override
  void dispose() {
    _hopping.dispose();
    _ringing.dispose();
    super.dispose();
  }

  void _hopStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    setState(() => _hop = null);
    _syncRing();
  }

  /// Whether two states draw the same board; screens hand over fresh copies of an unchanged state.
  static bool _sameState(GameState a, GameState b) {
    if (identical(a, b)) return true;
    if (a.turn != b.turn || a.phase != b.phase || a.die != b.die || a.seats.length != b.seats.length) return false;
    for (var seat = 0; seat < a.seats.length; seat++) {
      final (x, y) = (a.seats[seat].tokens, b.seats[seat].tokens);
      if (x.length != y.length) return false;
      for (var token = 0; token < x.length; token++) {
        if (x[token] != y[token]) return false;
      }
    }
    return true;
  }

  /// The hop for the move that turned [before] into [after], or null when [after] does not follow a move.
  static _Hop? _hopBetween(GameState before, GameState after) {
    if (before.phase != Phase.move || before.seats.length != after.seats.length) return null;
    final seat = before.turn;
    final from = before.seats[seat].tokens;
    final to = after.seats[seat].tokens;
    if (from.length != to.length) return null;
    final moved = [
      for (var token = 0; token < from.length; token++)
        if (from[token] != to[token]) token,
    ];
    if (moved.length != 1) return null;
    final token = moved.single;
    final path = hopPath(seat, token, from[token], before.die);
    if (path.isEmpty) return null;
    final start = placeTokens(before).firstWhere((placed) => placed.seat == seat && placed.token == token).box;
    return (before: before, seat: seat, token: token, start: start, path: path);
  }

  bool _isChoice(int seat, int token) => _hop == null && seat == widget.state.turn && widget.choices.contains(token);

  void _tap(Offset local, double cell, int turns) {
    final onChoose = widget.onChoose;
    if (onChoose == null || _hop != null) return;
    final seat = widget.state.turn;
    final ringed = [
      for (final placed in placeTokens(widget.state))
        if (_isChoice(placed.seat, placed.token))
          (token: placed.token, position: widget.state.seats[seat].tokens[placed.token], box: turnSpot(placed.box, turns)),
    ];
    final token = tapChoice(ringed, (x: local.dx / cell, y: local.dy / cell));
    if (token != null) onChoose(token);
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cell = constraints.maxWidth / boardCells;
          final turns = viewTurns(widget.viewSeat);
          final hop = _hop;
          final shown = hop?.before ?? widget.state;
          final placed = [
            for (final token in placeTokens(shown))
              if (hop == null || token.seat != hop.seat || token.token != hop.token)
                (seat: token.seat, token: token.token, box: turnSpot(token.box, turns)),
          ];
          final landings = hop == null ? landingSpots(widget.state, widget.choices) : const <PlacedToken>[];
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: (details) => _tap(details.localPosition, cell, turns),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: BoardPainter(turns: turns)),
                ),
                for (final token in placed)
                  if (!_isChoice(token.seat, token.token))
                    _at(
                      token.box,
                      cell,
                      key: ValueKey('token-${token.seat}-${token.token}'),
                      child: _piece(token.seat, token.token, token.box, cell),
                    ),
                // Outlines above other pieces, so a capture or a block at the landing square still shows one, but under every ringed piece, which they never cover.
                for (final landing in landings)
                  _at(
                    turnSpot(landing.box, turns),
                    cell,
                    key: ValueKey('landing-${landing.token}'),
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: LandingOutline(seat: landing.seat, token: landing.token),
                      ),
                    ),
                  ),
                // Choices last, so they paint above any piece or outline they share a square with.
                for (final token in placed)
                  if (_isChoice(token.seat, token.token))
                    _at(token.box, cell, key: ValueKey('token-${token.seat}-${token.token}'), child: _choice(token, cell)),
                if (hop != null) _hopper(hop, cell, turns),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _at(Spot box, double cell, {Key? key, required Widget child}) => Positioned(
    key: key,
    left: (box.x - box.size / 2) * cell,
    top: (box.y - box.size / 2) * cell,
    width: box.size * cell,
    height: box.size * cell,
    child: child,
  );

  /// The hopping piece: it glides from square to square, lifting a little at the top of each hop.
  Widget _hopper(_Hop hop, double cell, int turns) => AnimatedBuilder(
    key: ValueKey('token-${hop.seat}-${hop.token}'),
    animation: _hopping,
    builder: (context, _) {
      final spots = [hop.start, ...hop.path].map((spot) => turnSpot(spot, turns)).toList();
      final progress = _hopping.value * hop.path.length;
      final step = progress.floor().clamp(0, hop.path.length - 1);
      final within = (progress - step).clamp(0.0, 1.0);
      final from = spots[step];
      final to = spots[step + 1];
      double between(double a, double b) => a + (b - a) * within;
      final box = (x: between(from.x, to.x), y: between(from.y, to.y), size: between(from.size, to.size));
      final lift = 1 + 0.25 * math.sin(math.pi * within);
      return _at(
        box,
        cell,
        child: Transform.scale(scale: lift, child: _piece(hop.seat, hop.token, box, cell)),
      );
    },
  );

  Widget _piece(int seat, int token, Spot box, double cell) => Padding(
    padding: EdgeInsets.all(box.size * cell * 0.08),
    child: TokenPiece(seat: seat, token: token),
  );

  /// A piece that can move: lifted inside its turning ring. The ring reaches a little past the piece's box, never catching taps of its own.
  Widget _choice(PlacedToken token, double cell) {
    final colour = homeStyles[token.seat].colour;
    return Stack(
      key: ValueKey('choice-${token.token}'),
      alignment: Alignment.topLeft,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Transform.scale(
            scale: 1.3,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _ringing,
                builder: (context, _) => CustomPaint(
                  painter: ChoiceRingPainter(colour: colour, turn: _ringing.value),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: Transform.translate(
            offset: Offset(0, -token.box.size * cell * 0.08),
            child: Transform.scale(
              scale: 1.08,
              child: TokenPiece(seat: token.seat, token: token.token),
            ),
          ),
        ),
      ],
    );
  }
}

/// One piece: the turned pawn in its home's colour, numbered 1–4 on its head. Every seat plays the same shape.
class TokenPiece extends StatelessWidget {
  const TokenPiece({super.key, required this.seat, required this.token});

  final int seat;
  final int token;

  HomeStyle get style => homeStyles[seat];

  /// Number shown on the piece.
  String get number => '${token + 1}';

  @override
  Widget build(BuildContext context) => Pawn(seat: seat, number: number);
}

/// Faint outline of a piece on the square it would land on: the pawn as a thin dark line with a white halo, so it reads on any square, including its own start, and its number, with no fill.
class LandingOutline extends StatelessWidget {
  const LandingOutline({super.key, required this.seat, required this.token});

  /// Opacity of the outline and its number.
  static const double faint = 0.6;

  final int seat;
  final int token;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final head = side * pawnHead.radius * 2 * 0.7;
        return Opacity(
          opacity: faint,
          child: CustomPaint(
            painter: const _OutlinePainter(),
            child: Stack(
              alignment: Alignment.topLeft,
              children: [
                Positioned(
                  left: side * pawnHead.x - head / 2,
                  top: side * pawnHead.y - head / 2,
                  width: head,
                  height: head,
                  child: FittedBox(
                    child: Text(
                      '${token + 1}',
                      style: TextStyle(
                        color: BoardColours.ink,
                        fontWeight: FontWeight.w800,
                        height: 1,
                        shadows: [
                          for (final offset in const [Offset(1, 0), Offset(-1, 0), Offset(0, 1), Offset(0, -1)])
                            Shadow(color: BoardColours.surface, offset: offset * (side * 0.02).clamp(0.5, 1.5)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OutlinePainter extends CustomPainter {
  const _OutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.shortestSide;
    final path = pawnPath((Offset.zero & size).deflate(width * 0.1));
    Paint stroke(double share, Color colour) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * share
      ..strokeJoin = StrokeJoin.round
      ..color = colour;
    canvas.drawPath(path, stroke(0.12, BoardColours.surface));
    canvas.drawPath(path, stroke(0.05, BoardColours.ink));
  }

  @override
  bool shouldRepaint(_OutlinePainter oldDelegate) => false;
}

/// The turning ring around a piece that can move: a halo in its colour that breathes, a ring in its colour edged in ink, and white dashes running round it. [turn] is the share of a full turn, 0–1; it stays at 0 with reduced motion.
class ChoiceRingPainter extends CustomPainter {
  const ChoiceRingPainter({required this.colour, required this.turn});

  final Color colour;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final breath = 0.5 + 0.5 * math.sin(turn * 4 * math.pi);
    canvas.drawCircle(
      centre,
      radius * (1.02 + 0.1 * breath),
      Paint()
        ..shader = RadialGradient(
          colors: [
            colour.withValues(alpha: 0),
            colour.withValues(alpha: 0.45 - 0.2 * breath),
            colour.withValues(alpha: 0),
          ],
          stops: const [0.55, 0.8, 1],
        ).createShader(Rect.fromCircle(center: centre, radius: radius * 1.12)),
    );
    final ring = radius * 0.86;
    final width = radius * 0.2;
    canvas.drawCircle(
      centre,
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width + 2
        ..color = BoardColours.ink,
    );
    canvas.drawCircle(
      centre,
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = colour,
    );
    const dashes = 8;
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.55
      ..strokeCap = StrokeCap.round
      ..color = BoardColours.surface;
    final box = Rect.fromCircle(center: centre, radius: ring);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(box, turn * 2 * math.pi + i * 2 * math.pi / dashes, math.pi / dashes * 0.9, false, dash);
    }
  }

  @override
  bool shouldRepaint(ChoiceRingPainter oldDelegate) => oldDelegate.turn != turn || oldDelegate.colour != colour;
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
      canvas.drawRect(
        yard,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(style.colour, BoardColours.surface, 0.12)!, style.colour, Color.lerp(style.colour, style.lip, 0.5)!],
          ).createShader(yard),
      );
      // A white lacquer inset with four nests where the pawns rest.
      final inset = RRect.fromRectAndRadius(yard.deflate(cell * 0.75), Radius.circular(cell * 0.9));
      canvas.drawRRect(inset.shift(Offset(0, cell * 0.12)), Paint()..color = style.lip);
      canvas.drawRRect(inset, Paint()..color = BoardColours.surface);
      for (var token = 0; token < Board.tokensPerSeat; token++) {
        final spot = tokenSpot(seat, token, Board.yard);
        final centre = point((x: spot.x, y: spot.y));
        final radius = spot.size * cell * 0.46;
        canvas.drawCircle(centre, radius, Paint()..color = style.colour.withValues(alpha: 0.2));
        canvas.drawCircle(
          centre,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (cell * 0.1).clamp(1, 3)
            ..color = style.colour,
        );
      }

      for (final value in homeColumnCells(seat)) {
        canvas.drawRect(cellRect(value), Paint()..color = style.colour);
        canvas.drawRect(cellRect(value), line);
      }

      final triangle = finishTriangle(seat).map(point).toList();
      canvas.drawPath(Path()..addPolygon(triangle, true), Paint()..color = style.colour);
      canvas.drawPath(
        Path()..addPolygon(triangle, true),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (cell * 0.06).clamp(1, 2)
          ..strokeJoin = StrokeJoin.round
          ..color = BoardColours.surface,
      );
    }

    for (var square = 0; square < trackCells.length; square++) {
      final rect = cellRect(trackCells[square]);
      final start = Board.startSquares.indexOf(square);
      if (start >= 0) {
        final style = homeStyles[start];
        canvas.drawRect(rect, Paint()..color = style.colour);
        canvas.drawCircle(
          rect.center,
          cell * 0.27,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (cell * 0.09).clamp(1, 3)
            ..color = style.label,
        );
      } else if (Board.starSquares.contains(square)) {
        final star = starPath(rect.deflate(cell * 0.12));
        canvas.drawPath(star, Paint()..color = BoardColours.star);
        canvas.drawPath(star, ink);
      }
      canvas.drawRect(rect, line);
    }

    canvas.drawRect(Rect.fromLTWH(6 * cell, 6 * cell, 3 * cell, 3 * cell), ink);
  }

  @override
  bool shouldRepaint(BoardPainter oldDelegate) => oldDelegate.turns != turns;
}

/// The board's card: a white lacquered edge and one deep shadow, so the board reads as an object lying on the felt and coloured yards never meet it.
class BoardCard extends StatelessWidget {
  const BoardCard({super.key, required this.child});

  static const double edge = 6;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BoardColours.surface,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [BoxShadow(color: Color(0x8C0A0214), blurRadius: 28, offset: Offset(0, 12))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(edge),
        child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(7)), child: child),
      ),
    );
  }
}
