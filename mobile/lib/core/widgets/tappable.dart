import 'package:ludo/core/button_tap.dart';
import 'package:material_ui/material_ui.dart';

// A tap area with no ripple (user rule) and a light vibration. Its empty parts take taps too. A null [onTap] disables it.
class Tappable extends StatelessWidget {
  const Tappable({required this.onTap, required this.child, super.key});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: buttonTap(onTap),
      child: child,
    ),
  );
}
