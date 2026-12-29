import 'package:ludo/core/haptics.dart';
import 'package:material_ui/material_ui.dart';

// The main button of the app: filled and as wide as its space. A null [onPressed] disables it.
class MainButton extends StatelessWidget {
  const MainButton(
    this.label, {
    required this.onPressed,
    this.secondary = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  // Quieter, for when another button on the screen comes first.
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final button = secondary ? FilledButton.tonal : FilledButton.new;
    return button(
      onPressed: withHaptic(onPressed),
      // On one line, smaller where half a screen is too narrow for it.
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    );
  }
}
