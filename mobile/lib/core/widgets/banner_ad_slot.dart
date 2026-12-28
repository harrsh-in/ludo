import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

const showAdPlaceholder = true;

// The place of the banner ad. Adding the ad SDK replaces only the content of this widget (docs/LUDO_UI_SPEC.md section 6).
class BannerAdSlot extends StatelessWidget {
  const BannerAdSlot({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: bannerHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.subtle,
        border: Border(
          top: BorderSide(color: colors.border, width: hairlineWidth),
        ),
      ),
      child: showAdPlaceholder
          ? Text('Ad Space', style: captionStyle.copyWith(color: colors.muted))
          : null,
    );
  }
}
