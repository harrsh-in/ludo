import 'package:ludo/core/layout.dart';
import 'package:material_ui/material_ui.dart';

// What asks for attention: [builder] gets a value that swings from 0 to 1 and back. It rests halfway when the phone asks for no animations.
class Swinging extends StatefulWidget {
  const Swinging({required this.builder, super.key});

  final Widget Function(BuildContext context, double value) builder;

  @override
  State<Swinging> createState() => _SwingingState();
}

class _SwingingState extends State<Swinging>
    with SingleTickerProviderStateMixin {
  late final _swing = AnimationController(vsync: this, duration: swingDuration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _swing
        ..stop()
        ..value = 0.5;
    } else {
      _swing.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _swing,
    builder: (context, _) => widget.builder(context, _swing.value),
  );
}
