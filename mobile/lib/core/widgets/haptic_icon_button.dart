import 'package:ludo/core/haptics.dart';
import 'package:material_ui/material_ui.dart';

// An icon button with a light vibration. Its [tooltip] is also what a screen reader says.
class HapticIconButton extends StatelessWidget {
  const HapticIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: withHaptic(onPressed),
    icon: Icon(icon),
  );
}
