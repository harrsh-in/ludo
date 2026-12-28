import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/banner_ad_slot.dart';
import 'package:material_ui/material_ui.dart';

// The frame of every screen: its content in the middle, which scrolls only when it does not fit, an optional [footer] that stays in place, and the banner slot at the bottom, behind the keyboard.
class AppScreen extends StatelessWidget {
  const AppScreen({
    required this.children,
    this.appBar,
    this.footer,
    super.key,
  });

  final PreferredSizeWidget? appBar;
  final Widget? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: appBar,
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(sidePadding),
                child: Column(spacing: space12, children: children),
              ),
            ),
          ),
          if (footer case final footer?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                sidePadding,
                0,
                sidePadding,
                sidePadding,
              ),
              child: footer,
            ),
        ],
      ),
    ),
    bottomNavigationBar: const SafeArea(top: false, child: BannerAdSlot()),
  );
}
