import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/button_tap.dart';
import 'package:material_ui/material_ui.dart';

// An icon button with a light vibration. Its [tooltip] is also what a screen reader says.
class HapticIconButton extends StatelessWidget {
  const HapticIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.highlighted = false,
    this.destructive = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  // Filled in the accent, for what to tap next.
  final bool highlighted;
  // Filled in the red of what deletes.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = highlighted
        ? colors.highlight
        : destructive
        ? colors.errorFill
        : null;
    return IconButton(
      style: fill == null
          ? null
          : IconButton.styleFrom(
              backgroundColor: fill,
              foregroundColor: colors.onHighlight,
            ),
      tooltip: tooltip,
      onPressed: buttonTap(onPressed),
      icon: Icon(icon),
    );
  }
}
