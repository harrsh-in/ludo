import 'package:ludo/core/die_throw.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/die_painter.dart';
import 'package:material_ui/material_ui.dart';

// The die in its box, resting on [value]. It is thrown to it where it stands when a roll starts, over [rollTime].
class DieView extends StatefulWidget {
  const DieView({
    required this.value,
    required this.rollTime,
    required this.size,
    this.angled = false,
    this.isHeld = false,
    super.key,
  });

  final int? value;
  // Set while the die rolls.
  final Duration? rollTime;
  final double size;
  final bool angled;
  // Lifted off the floor of its box, while the number is still to be told.
  final bool isHeld;

  @override
  State<DieView> createState() => _DieViewState();
}

class _DieViewState extends State<DieView> with SingleTickerProviderStateMixin {
  late final _roll = AnimationController(vsync: this, value: 1);
  late var _die = DieThrow.still(widget.value ?? 1);

  @override
  void initState() {
    super.initState();
    // Online, a game can be opened in the middle of a roll.
    _throw(null);
  }

  // Throws from the face [from] to the value of the widget, when a roll is under way.
  void _throw(int? from) {
    if ((widget.value, widget.rollTime) case (final value?, final rollTime?)) {
      _die = DieThrow(from ?? 1, value);
      _roll
        ..duration = rollTime
        ..forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(DieView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    if (value == null) return;
    if (widget.rollTime != null) {
      // Online, steps can be skipped, so a new number during a roll is thrown too.
      if (oldWidget.rollTime == null || value != oldWidget.value) {
        _throw(oldWidget.value);
      }
    } else if (value != oldWidget.value) {
      // Online, the roll can be missed while the line is down.
      _die = DieThrow.still(value);
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: widget.isHeld ? heldDieLift : 0),
    duration: fadeDuration,
    builder: (_, held, _) => CustomPaint(
      size: Size.square(widget.size),
      painter: DiePainter(
        die: _die,
        progress: _roll,
        held: held,
        angled: widget.angled,
      ),
    ),
  );
}
