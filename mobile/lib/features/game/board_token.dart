import 'dart:math';

import 'package:ludo/core/layout.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/widgets/pin_painter.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// A token on the board. It hops along [walk] while it moves, and slides when its square changes. [spot] and [walk] are in board squares.
class BoardToken extends StatefulWidget {
  const BoardToken({
    required this.color,
    required this.steps,
    required this.spot,
    required this.walk,
    required this.walkTime,
    required this.square,
    required this.label,
    required this.onTap,
    super.key,
  });

  final SeatColor color;
  final int steps;
  final Rect spot;
  final List<Rect> walk;
  final Duration? walkTime;
  // The size of one board square.
  final double square;
  final String label;
  // Set when the token can be chosen, for screen readers. Taps go through the board.
  final VoidCallback? onTap;

  @override
  State<BoardToken> createState() => _BoardTokenState();
}

class _BoardTokenState extends State<BoardToken>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this, value: 1);
  // The way of the motion under way, from where it began.
  late var _way = [widget.spot];
  var _isHopping = false;
  // How many squares of this way have sounded.
  var _landed = 0;

  @override
  void initState() {
    super.initState();
    _motion.addListener(_soundLanding);
    // Online, a game can be opened in the middle of a move.
    _setOff(isCaptured: false);
  }

  void _soundLanding() {
    if (!_isHopping) return;
    final landed = (_motion.value * (_way.length - 1)).floor();
    if (landed > _landed) {
      _landed = landed;
      playSound(Sound.move);
    }
  }

  @override
  void didUpdateWidget(BoardToken oldWidget) {
    super.didUpdateWidget(oldWidget);
    _setOff(
      isCaptured: oldWidget.steps != yardSteps && widget.steps == yardSteps,
    );
  }

  // Goes from where the token is now along its walk, or to its spot, when that is somewhere new.
  void _setOff({required bool isCaptured}) {
    final BoardToken(:walk, :walkTime, :spot) = widget;
    final end = walk.isEmpty ? spot : walk.last;
    if (end == _way.last) return;
    final (rect, _) = _now;
    _way = [rect, if (walk.isEmpty) end else ...walk];
    _isHopping = walk.isNotEmpty;
    _landed = 0;
    _motion
      ..duration = _isHopping
          ? walkTime
          : isCaptured
          ? captureDuration
          : slideDuration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  // Where the token is now, and how far it is through the hop between two squares.
  (Rect, double) get _now {
    final legs = _way.length - 1;
    if (legs == 0) return (_way.single, 0);
    final along = _motion.value * legs;
    final leg = min(along.floor(), legs - 1);
    final part = along - leg;
    return (Rect.lerp(_way[leg], _way[leg + 1], part) ?? _way.last, part);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motion,
    child: Semantics(
      label: widget.label,
      button: widget.onTap != null,
      onTap: widget.onTap,
      child: CustomPaint(painter: PinPainter(widget.color)),
    ),
    builder: (context, child) {
      final (rect, part) = _now;
      final hop = _isHopping ? 0.3 * sin(pi * part) : 0.0;
      // A token that can be chosen is a little bigger.
      final unit =
          rect.width * widget.square * (widget.onTap == null ? 1 : 1.1);
      return Positioned.fromRect(
        rect: Rect.fromPoints(
          pinBox.topLeft * unit,
          pinBox.bottomRight * unit,
        ).shift(rect.center * widget.square),
        child: Transform.scale(scale: 1 + hop, child: child),
      );
    },
  );
}
