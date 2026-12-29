import 'package:ludo/core/button_tap.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// The main button of the app, as wide as its space. A null [onPressed] disables it.
class MainButton extends StatelessWidget {
  const MainButton(
    this.label, {
    required this.onPressed,
    this.secondary = false,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  // Outlined, for when another button on the screen comes first. Never a grey fill, as that says it is off.
  final bool secondary;
  // Lower and with smaller text, inside a card. Its tap area stays [tapTargetSize].
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final button = secondary ? OutlinedButton.new : FilledButton.new;
    return button(
      style: compact
          ? const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(
                Size.fromHeight(smallButtonHeight),
              ),
              textStyle: WidgetStatePropertyAll(smallButtonStyle),
            )
          : null,
      onPressed: buttonTap(onPressed),
      // On one line, smaller where half a screen is too narrow for it.
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    );
  }
}
