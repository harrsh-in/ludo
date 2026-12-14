// The lacquer toy look (docs/design/system.md): baingani felt under a lamp, turned pawns and lacquered blocks with a darker lip that push down when pressed.

import 'package:material_ui/material_ui.dart';

import 'board/homes.dart';
import 'motion.dart';

/// Baingani felt lit by one lamp behind the content, darker towards the screen's edges.
class Felt extends StatelessWidget {
  const Felt({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(0, -0.1),
        radius: 1.1,
        colors: [BoardColours.glow, BoardColours.felt, BoardColours.night],
        stops: [0, 0.55, 1],
      ),
    ),
    child: child,
  );
}

/// A lacquered block: a rounded face in [colour] standing on a [lip] of a darker shade, which the face pushes down onto when pressed. Disabled blocks are a dim outline on the felt with no lip.
///
/// TalkBack reads it as a button with its child's text. Keyboard focus draws a white ring.
class LacquerBlock extends StatefulWidget {
  const LacquerBlock({
    super.key,
    required this.child,
    required this.onPressed,
    this.colour = BoardColours.surface,
    this.lip = BoardColours.cardLip,
    this.radius = 16,
    this.minHeight = 56,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
  });

  /// Height of the lip under the face, and how far the face travels when pressed.
  static const double lipHeight = 5;

  final Widget child;
  final VoidCallback? onPressed;
  final Color colour;
  final Color lip;
  final double radius;

  /// Height of the face at normal text size; large text grows it.
  final double minHeight;
  final EdgeInsetsGeometry padding;

  @override
  State<LacquerBlock> createState() => _LacquerBlockState();
}

class _LacquerBlockState extends State<LacquerBlock> {
  var _down = false;
  var _focused = false;

  void _press(bool down) {
    if (widget.onPressed == null || _down == down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final radius = BorderRadius.circular(widget.radius);
    final travel = enabled ? (_down ? LacquerBlock.lipHeight : 0.0) : LacquerBlock.lipHeight;
    final duration = reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 70);
    final face = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      margin: EdgeInsets.only(top: travel, bottom: LacquerBlock.lipHeight - travel),
      constraints: BoxConstraints(minHeight: widget.minHeight),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: enabled ? widget.colour : null,
        borderRadius: radius,
        border: enabled
            ? Border.all(color: Color.lerp(widget.colour, BoardColours.surface, 0.25)!, width: 1)
            : Border.all(color: BoardColours.thread.withValues(alpha: 0.5), width: 1.5),
        gradient: enabled
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(widget.colour, BoardColours.surface, 0.18)!, widget.colour],
                stops: const [0, 0.5],
              )
            : null,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: enabled ? null : BoardColours.thread.withValues(alpha: 0.8)),
        child: widget.child,
      ),
    );
    // The face takes the block's own constraints, so a block given a width fills it.
    final block = Stack(
      alignment: Alignment.topLeft,
      fit: StackFit.passthrough,
      children: [
        if (enabled)
          Positioned.fill(
            top: LacquerBlock.lipHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.lip,
                borderRadius: radius,
                boxShadow: _down ? null : const [BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 6))],
              ),
            ),
          ),
        face,
        if (_focused)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius + 3),
                  border: Border.all(color: BoardColours.surface, width: 3),
                ),
              ),
            ),
          ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _press(true),
          onTapUp: (_) => _press(false),
          onTapCancel: () => _press(false),
          onTap: widget.onPressed,
          child: block,
        ),
      ),
    );
  }
}

/// A turned wooden pawn in [seat]'s lacquer, the same shape for every seat, with [number] on its head when given.
class Pawn extends StatelessWidget {
  const Pawn({super.key, required this.seat, this.number, this.size});

  final int seat;
  final String? number;

  /// Side of the pawn's square box; fills its parent when null.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final style = homeStyles[seat];
    final number = this.number;
    final pawn = CustomPaint(
      painter: PawnPainter(style),
      child: number == null
          ? null
          : LayoutBuilder(
              builder: (context, constraints) {
                final side = constraints.biggest.shortestSide;
                final head = side * pawnHead.radius * 2 * 0.72;
                return Stack(
                  alignment: Alignment.topLeft,
                  children: [
                    Positioned(
                      left: side * pawnHead.x - head / 2,
                      top: side * pawnHead.y - head / 2,
                      width: head,
                      height: head,
                      child: FittedBox(
                        child: Text(
                          number,
                          style: TextStyle(color: style.label, fontWeight: FontWeight.w800, height: 1),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
    final size = this.size;
    return size == null ? pawn : SizedBox.square(dimension: size, child: pawn);
  }
}

/// Paints a glossy pawn: a white halo and dark outline so it reads on any square, its own colour included, a lacquer body shaded towards its lip colour, and a highlight on the head.
class PawnPainter extends CustomPainter {
  const PawnPainter(this.style);

  final HomeStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final rect = Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side).deflate(side * 0.06);
    final path = pawnPath(rect);
    Paint stroke(double share, Color colour) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = side * share
      ..color = colour;
    canvas.drawPath(path, stroke(0.13, BoardColours.surface));
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(style.colour, BoardColours.surface, 0.2)!, style.colour, style.lip],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
    final head = Offset(rect.left + rect.width * pawnHead.x, rect.top + rect.height * pawnHead.y);
    final r = rect.width * pawnHead.radius;
    canvas.drawOval(
      Rect.fromCenter(center: head + Offset(-r * 0.38, -r * 0.45), width: r * 0.7, height: r * 0.42),
      Paint()..color = BoardColours.surface.withValues(alpha: 0.55),
    );
    canvas.drawPath(path, stroke(0.045, BoardColours.ink));
  }

  @override
  bool shouldRepaint(PawnPainter oldDelegate) => oldDelegate.style != style;
}
