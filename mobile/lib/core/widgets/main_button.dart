import 'package:ludo/core/haptics.dart';
import 'package:material_ui/material_ui.dart';

// The main button of the app: filled and as wide as its space. A null [onPressed] disables it.
class MainButton extends StatelessWidget {
  const MainButton(this.label, {required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      FilledButton(onPressed: withHaptic(onPressed), child: Text(label));
}
