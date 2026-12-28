import 'package:ludo/core/die_throw.dart';
import 'package:ludo/core/widgets/die_painter.dart';
import 'package:material_ui/material_ui.dart';

// The die in its box, resting on [value]. It is thrown to it where it stands when a roll starts, over [rollTime].
class DieView extends StatefulWidget {
  const DieView({
    required this.value,
    required this.rollTime,
    required this.size,
    this.angled = false,
    super.key,
  });

  final int? value;
  // Set while the die rolls.
  final Duration? rollTime;
  final double size;
  final bool angled;

  @override
  State<DieView> createState() => _DieViewState();
}

class _DieViewState extends State<DieView> with SingleTickerProviderStateMixin {
  late final _roll = AnimationController(vsync: this, value: 1);
  late var _die = DieThrow.still(widget.value ?? 1);

  @override
  void didUpdateWidget(DieView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    if (value == null) return;
    if (widget.rollTime case final rollTime?) {
      if (oldWidget.rollTime != null) return;
      _die = DieThrow(oldWidget.value ?? 1, value);
      _roll
        ..duration = rollTime
        ..forward(from: 0);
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
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(widget.size),
    painter: DiePainter(die: _die, progress: _roll, angled: widget.angled),
  );
}
