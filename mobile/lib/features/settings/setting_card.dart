import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:material_ui/material_ui.dart';

// The card of one setting.
class SettingCard extends StatelessWidget {
  const SettingCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    constraints: const BoxConstraints(minHeight: buttonHeight),
    padding: const EdgeInsets.symmetric(horizontal: space14, vertical: space8),
    alignment: Alignment.center,
    decoration: outlinedBox(context.colors),
    child: child,
  );
}
