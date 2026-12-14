// Seat panels above and below the board (docs/design/system.md, compact match layout). Each seat's panel sits by its home's corner of the turned board and holds its home shape, its name and its own die. The seat to move is a white card; the others are outlines on the cloth. The change is instant, never animated.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../motion.dart';
import '../rules/engine.dart';
import 'labels.dart';
import 'offline_match.dart' show SeatRoll;

/// One row of two seat panels: the seats drawn at the board's top corners, or at its bottom corners.
///
/// Seen from [viewSeat], whose home is bottom-left, seats run clockwise: the next seat top-left, then top-right, then bottom-right.
class SeatRow extends StatelessWidget {
  const SeatRow({super.key, required this.state, required this.rolls, required this.viewSeat, required this.top, this.shared = false});

  static const double gap = 8;

  final GameState state;
  final List<SeatRoll?> rolls;
  final int viewSeat;

  /// Whether this is the row above the board.
  final bool top;

  /// Whether several players share this phone: each human seat shows its colour and each bot Computer.
  final bool shared;

  /// Seats in this row, left then right.
  List<int> get seats {
    int at(int step) => (viewSeat + step) % Board.seats;
    return top ? [at(1), at(2)] : [at(0), at(3)];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final botName = shared ? l.seatComputer : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        spacing: gap,
        children: [
          for (final seat in seats)
            Expanded(
              child: SeatPanel(
                seat: seat,
                name: state.seats[seat].kind == SeatKind.bot ? botName : null,
                spokenName: seatName(l, state, seat, shared: shared),
                toMove: state.phase != Phase.ended && state.turn == seat,
                roll: rolls[seat],
                alignEnd: seat == seats.last,
              ),
            ),
        ],
      ),
    );
  }
}

class SeatPanel extends StatelessWidget {
  const SeatPanel({
    super.key,
    required this.seat,
    required this.toMove,
    required this.roll,
    this.alignEnd = false,
    this.name,
    this.spokenName,
  });

  /// Height at normal text size. Large text shrinks the name to fit rather than growing the panel.
  static const double height = 48;

  final int seat;

  /// Name shown beside the home shape; the seat's colour when null.
  final String? name;

  /// Name TalkBack reads for the panel; [name] when null.
  final String? spokenName;

  /// Whether this seat is to move: drawn as a white card.
  final bool toMove;
  final SeatRoll? roll;

  /// Whether the panel sits at the right-hand corner: the die then sits on the outer, right-hand side.
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = this.name ?? colourName(l, seat);
    final spoken = spokenName ?? name;
    final roll = this.roll;
    final ink = toMove ? BoardColours.ink : BoardColours.thread;
    final shape = HomeMark(seat: seat);
    final label = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(
          name,
          maxLines: 1,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: ink),
        ),
      ),
    );
    final die = SeatDie(key: ValueKey('die-$seat'), seat: seat, roll: roll);
    final children = [shape, const SizedBox(width: 8), label, const Spacer(), die];
    return Semantics(
      key: ValueKey('panel-$seat'),
      container: true,
      label: roll == null ? spoken : l.seatLastRoll(spoken, roll.die),
      child: ExcludeSemantics(
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: toMove ? BoardColours.surface : null,
            border: Border.all(color: toMove ? BoardColours.surface : BoardColours.thread, width: 1.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: alignEnd ? children.reversed.toList() : children),
        ),
      ),
    );
  }
}

/// A seat's home shape filled in its colour with a thin white edge, so it reads on the cloth and on a white card.
class HomeMark extends StatelessWidget {
  const HomeMark({super.key, required this.seat, this.size = 20});

  final int seat;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: CustomPaint(painter: _ShapePainter(homeStyles[seat])));
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter(this.style);

  final HomeStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(shapePath(style.shape, rect), Paint()..color = style.colour);
    canvas.drawPath(
      shapePath(style.shape, rect),
      Paint()
        ..color = BoardColours.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_ShapePainter old) => old.style != style;
}

/// A seat's die in its colour. Each new roll tumbles for [tumble], turning through other faces, then lands on the accepted number in dots. With reduced motion it shows the number at once. Before the seat's first roll the face is blank.
///
/// The tumble only draws: the roll is already accepted, so it never delays a window or the next action.
class SeatDie extends StatefulWidget {
  const SeatDie({super.key, required this.seat, required this.roll});

  static const double size = 32;
  static const Duration tumble = Duration(milliseconds: 500);

  final int seat;
  final SeatRoll? roll;

  @override
  State<SeatDie> createState() => _SeatDieState();
}

class _SeatDieState extends State<SeatDie> with SingleTickerProviderStateMixin {
  late final AnimationController _tumbling = AnimationController(vsync: this, duration: SeatDie.tumble);

  @override
  void didUpdateWidget(SeatDie old) {
    super.didUpdateWidget(old);
    final roll = widget.roll;
    if (roll == null || roll.serial == old.roll?.serial) return;
    if (reduceMotion(context)) {
      _tumbling.value = 1;
    } else {
      _tumbling.forward(from: 0);
    }
  }

  @override
  void initState() {
    super.initState();
    _tumbling.value = 1;
  }

  @override
  void dispose() {
    _tumbling.dispose();
    super.dispose();
  }

  /// Face shown at tumble progress [t]: a new face every fifth of the tumble, never the same twice in a row, the accepted number last.
  static int _face(SeatRoll roll, double t) {
    if (t >= 1) return roll.die;
    final step = (t * 5).floor();
    final face = (roll.serial * 7 + step * 4) % 6 + 1;
    return face == roll.die && step == 4 ? face % 6 + 1 : face;
  }

  @override
  Widget build(BuildContext context) {
    final style = homeStyles[widget.seat];
    return AnimatedBuilder(
      animation: _tumbling,
      builder: (context, _) {
        final roll = widget.roll;
        final t = _tumbling.value;
        final face = roll == null ? 0 : _face(roll, t);
        final turn = (1 - Curves.easeOut.transform(t)) * math.pi * 3;
        return Transform.rotate(
          angle: turn,
          child: SizedBox.square(
            dimension: SeatDie.size,
            child: CustomPaint(
              painter: DieFacePainter(face: face, colour: style.colour, dots: style.label),
            ),
          ),
        );
      },
    );
  }
}

/// A die face in [colour] with [face] dots in [dots], or blank for 0.
class DieFacePainter extends CustomPainter {
  const DieFacePainter({required this.face, required this.colour, required this.dots});

  final int face;
  final Color colour;
  final Color dots;

  /// Dot centres for faces 1–6 on a 3 × 3 grid, indexed 0–8 row by row.
  static const List<List<int>> layouts = [
    [4],
    [2, 6],
    [2, 4, 6],
    [0, 2, 6, 8],
    [0, 2, 4, 6, 8],
    [0, 2, 3, 5, 6, 8],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final body = RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(size.width * 0.2));
    canvas.drawRRect(body, Paint()..color = colour);
    canvas.drawRRect(
      body,
      Paint()
        ..color = BoardColours.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    if (face < 1 || face > 6) return;
    final dot = Paint()..color = dots;
    final step = size.width / 4;
    for (final index in layouts[face - 1]) {
      canvas.drawCircle(Offset(step * (index % 3 + 1), step * (index ~/ 3 + 1)), size.width * 0.09, dot);
    }
  }

  @override
  bool shouldRepaint(DieFacePainter old) => old.face != face || old.colour != colour || old.dots != dots;
}
