import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:material_ui/material_ui.dart';

// The bar of a screen that was opened from another one.
class BackBar extends StatelessWidget implements PreferredSizeWidget {
  const BackBar(this.title, {this.actions, super.key});

  final Widget title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(appBarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    leading: HapticIconButton(
      icon: Icons.arrow_back,
      tooltip: 'Back',
      // Not context.pop, which would skip a screen that asks before it closes.
      onPressed: () => Navigator.maybePop(context),
    ),
    title: title,
    actions: actions,
  );
}
