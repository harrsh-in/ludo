import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:material_ui/material_ui.dart';

// The button that opens the rules.
class HowToPlayButton extends StatelessWidget {
  const HowToPlayButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => HapticIconButton(
    icon: Icons.help_outline,
    tooltip: 'How to play',
    onPressed: onPressed,
  );
}
