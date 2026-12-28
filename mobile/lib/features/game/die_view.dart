import 'package:ludo/features/game/die_painter.dart';
import 'package:ludo/features/game/die_spin.dart';
import 'package:material_ui/material_ui.dart';

// The die, resting on [value]. It tumbles to it when a roll starts, over [rollTime].
class DieView extends StatefulWidget {
  const DieView({
    required this.value,
    required this.rollTime,
    required this.size,
    super.key,
  });

  final int? value;
  // Set while the die rolls.
  final Duration? rollTime;
  final double size;

  @override
  State<DieView> createState() => _DieViewState();
}

class _DieViewState extends State<DieView> with SingleTickerProviderStateMixin {
  late final _roll = AnimationController(vsync: this, value: 1);
  late var _spin = DieSpin.still(widget.value ?? 1);

  @override
  void didUpdateWidget(DieView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.value, widget.rollTime) case (final value?, final rollTime?)
        when oldWidget.rollTime == null) {
      _spin = DieSpin.roll(oldWidget.value ?? 1, value);
      _roll
        ..duration = rollTime
        ..forward(from: 0);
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
    painter: DiePainter(spin: _spin, roll: _roll),
  );
}
