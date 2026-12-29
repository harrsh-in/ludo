import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/banner_ad_slot.dart';
import 'package:material_ui/material_ui.dart';

// The frame of every screen: its content in the middle, which scrolls only when it does not fit, an optional [footer] that stays in place, and the banner slot at the bottom, behind the keyboard.
class AppScreen extends StatelessWidget {
  const AppScreen({required this.children, this.appBar, this.footer, super.key})
    : body = null;

  // For a screen that sizes itself to the phone and never scrolls.
  const AppScreen.fixed({required Widget this.body, this.appBar, super.key})
    : children = const [],
      footer = null;

  final PreferredSizeWidget? appBar;
  final Widget? footer;
  final List<Widget> children;
  final Widget? body;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: appBar,
    body: SafeArea(
      child:
          body ??
          Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(sidePadding),
                    child: Column(spacing: space12, children: children),
                  ),
                ),
              ),
              // The line shows where content that scrolls goes under the footer.
              if (footer case final footer?)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    sidePadding,
                    space8,
                    sidePadding,
                    sidePadding,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: context.colors.subtle,
                        width: boldOutlineWidth,
                      ),
                    ),
                  ),
                  child: footer,
                ),
            ],
          ),
    ),
    bottomNavigationBar: const SafeArea(top: false, child: BannerAdSlot()),
  );
}
