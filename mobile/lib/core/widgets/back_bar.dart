import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:material_ui/material_ui.dart';

// Puts the back tile [sidePadding] from the edge, in line with what is below it.
const _inset = sidePadding - (tapTargetSize - iconTileSize) / 2;

// The bar of a screen that was opened from another one.
class BackBar extends StatelessWidget implements PreferredSizeWidget {
  const BackBar(this.title, {this.actions, super.key});

  final Widget title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(appBarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    leadingWidth: _inset + tapTargetSize,
    // Centered, or the slot would stretch the tile.
    leading: Padding(
      padding: const EdgeInsets.only(left: _inset),
      child: Center(
        child: HapticIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          // Not context.pop, which would skip a screen that asks before it closes.
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
    ),
    title: title,
    actions: actions,
  );
}
