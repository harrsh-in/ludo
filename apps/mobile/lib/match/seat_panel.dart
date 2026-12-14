// Seat panels above and below the board (docs/design/system.md, compact match layout). Each seat's panel sits by its home's corner of the turned board and holds its pawn, its name and its own die. The seat to move is a block in its colour; the others are dark felt. The change is instant, never animated.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board/homes.dart';
import '../lacquer.dart';
import '../l10n/app_localizations.dart';
import '../motion.dart';
import '../rules/engine.dart';
import 'labels.dart';
import 'offline_match.dart' show SeatRoll;

/// One row of two seat panels: the seats drawn at the board's top corners, or at its bottom corners.
///
/// Seen from [viewSeat], whose home is bottom-left, seats run clockwise: the next seat top-left, then top-right, then bottom-right.
class SeatRow extends StatelessWidget {
  const SeatRow({
    super.key,
    required this.state,
    required this.rolls,
    required this.viewSeat,
    required this.top,
    this.shared = false,
    this.rollSeat,
    this.onRoll,
  });

  static const double gap = 8;

  /// Height of a row: a panel and its padding.
  static const double height = SeatPanel.height + 6;

  final GameState state;
  final List<SeatRoll?> rolls;
  final int viewSeat;

  /// Whether this is the row above the board.
  final bool top;

  /// Whether several players share this phone: each human seat shows its colour and each bot Computer.
  final bool shared;

  /// Seat whose die rolls when tapped, while this phone may roll for it.
  final int? rollSeat;
  final VoidCallback? onRoll;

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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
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
                onDieTap: seat == rollSeat ? onRoll : null,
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
    this.onDieTap,
  });

  /// Height at normal text size. Large text shrinks the name to fit rather than growing the panel.
  static const double height = 56;

  final int seat;

  /// Name shown beside the pawn; the seat's colour when null.
  final String? name;

  /// Name TalkBack reads for the panel; [name] when null.
  final String? spokenName;

  /// Whether this seat is to move: drawn as a block in its colour.
  final bool toMove;
  final SeatRoll? roll;

  /// Whether the panel sits at the right-hand corner: the die then sits on the outer, right-hand side.
  final bool alignEnd;

  /// Called when the die is tapped: set only while this phone may roll for the seat. Taps add no TalkBack node; Roll stays the accessible path.
  final VoidCallback? onDieTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final style = homeStyles[seat];
    final name = this.name ?? colourName(l, seat);
    final spoken = spokenName ?? name;
    final roll = this.roll;
    final ink = toMove ? style.label : BoardColours.thread;
    final label = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(
          name,
          maxLines: 1,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ink),
        ),
      ),
    );
    // Always wrapped, so the die keeps its state, and its tumble, when tapping stops being offered.
    final die = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onDieTap,
      child: SeatDie(key: ValueKey('die-$seat'), seat: seat, roll: roll),
    );
    final children = [Pawn(seat: seat, size: 28), const SizedBox(width: 6), label, const Spacer(), die];
    return Semantics(
      key: ValueKey('panel-$seat'),
      container: true,
      label: roll == null ? spoken : l.seatLastRoll(spoken, roll.die),
      child: ExcludeSemantics(
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: toMove ? style.colour : BoardColours.night.withValues(alpha: 0.55),
            border: Border.all(
              color: toMove ? Color.lerp(style.colour, BoardColours.surface, 0.35)! : BoardColours.thread.withValues(alpha: 0.22),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: toMove ? [BoxShadow(color: style.lip, offset: const Offset(0, 4))] : null,
          ),
          child: Row(children: alignEnd ? children.reversed.toList() : children),
        ),
      ),
    );
  }
}

/// A seat's die: white lacquer with ink dots and a rim in its colour, so it reads on any panel. Each new roll leaps off the panel for [tumble]: it grows, spins and flicks through other faces, lands on the accepted number with a bounce and a burst ring in the seat's colour. With reduced motion it shows the number at once. Before the seat's first roll the face is blank.
///
/// The tumble only draws: the roll is already accepted, so it never delays a window or the next action.
class SeatDie extends StatefulWidget {
  const SeatDie({super.key, required this.seat, required this.roll});

  static const double size = 40;
  static const Duration tumble = Duration(milliseconds: 800);

  /// Share of [tumble] spent in the air; the rest is the landing bounce on the accepted number.
  static const double airborne = 0.8;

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

  /// Face shown at tumble progress [t]: a new face every eighth of the flight, never the same twice in a row and never the accepted number, which shows from the landing on.
  static int _face(SeatRoll roll, double t) {
    if (t >= SeatDie.airborne) return roll.die;
    final step = (t / SeatDie.airborne * 8).floor();
    final face = (roll.serial * 7 + step * 4) % 6 + 1;
    return face == roll.die ? face % 6 + 1 : face;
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
        final flight = (t / SeatDie.airborne).clamp(0.0, 1.0);
        final height = t < SeatDie.airborne ? math.sin(math.pi * flight) : 0.0;
        final landing = t < SeatDie.airborne ? 0.0 : (t - SeatDie.airborne) / (1 - SeatDie.airborne);
        final bounce = t < SeatDie.airborne || t >= 1 ? 0.0 : math.sin(math.pi * landing);
        final scale = 1 + 0.8 * height + 0.12 * bounce;
        final turn = (1 - Curves.easeOut.transform(flight)) * math.pi * 4;
        return SizedBox.square(
          dimension: SeatDie.size,
          child: Stack(
            alignment: Alignment.topLeft,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset(0, -SeatDie.size * 0.35 * height),
                  child: Transform.rotate(
                    angle: turn,
                    child: Transform.scale(
                      scale: scale,
                      child: CustomPaint(
                        painter: DieFacePainter(face: face, colour: style.colour, lift: height),
                      ),
                    ),
                  ),
                ),
              ),
              if (t > SeatDie.airborne && t < 1)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _BurstPainter(colour: style.colour, progress: landing),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The ring that bursts out of a die as it lands, growing and fading in the seat's colour.
class _BurstPainter extends CustomPainter {
  const _BurstPainter({required this.colour, required this.progress});

  final Color colour;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOut.transform(progress);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width * (0.55 + 0.6 * eased),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * (1 - eased) + 1
        ..color = colour.withValues(alpha: 1 - eased),
    );
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress || old.colour != colour;
}

/// A white die face with [face] ink dots, or blank for 0, rimmed in [colour]. [lift], 0–1, deepens its shadow while it is in the air.
class DieFacePainter extends CustomPainter {
  const DieFacePainter({required this.face, required this.colour, this.lift = 0});

  final int face;
  final Color colour;
  final double lift;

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
    final radius = Radius.circular(size.width * 0.24);
    final body = RRect.fromRectAndRadius(rect.deflate(1.5), radius);
    canvas.drawRRect(
      body.shift(Offset(0, 2 + 4 * lift)),
      Paint()
        ..color = Color.fromRGBO(10, 2, 20, 0.35 + 0.15 * lift)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 + 4 * lift),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BoardColours.surface, Color(0xFFEDE6F5)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.07,
    );
    if (face < 1 || face > 6) return;
    final dot = Paint()..color = BoardColours.ink;
    final step = size.width / 4;
    for (final index in layouts[face - 1]) {
      canvas.drawCircle(Offset(step * (index % 3 + 1), step * (index ~/ 3 + 1)), size.width * 0.095, dot);
    }
  }

  @override
  bool shouldRepaint(DieFacePainter old) => old.face != face || old.colour != colour || old.lift != lift;
}
