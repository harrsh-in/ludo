import 'package:material_ui/material_ui.dart';

// The font bundled in assets/fonts.
const appFont = 'Baloo 2';

// The type scale. Titles, names and buttons are bold, the rest is medium. Add a colour where used with `copyWith(color: ...)`.
const displayStyle = _AppTextStyle(56, FontWeight.w700);
const titleStyle = _AppTextStyle(28, FontWeight.w700);
const panelStyle = _AppTextStyle(22, FontWeight.w700);
const headingStyle = _AppTextStyle(18, FontWeight.w700);
const rowStyle = _AppTextStyle(15);
const smallButtonStyle = _AppTextStyle(15, FontWeight.w700);
const labelStyle = _AppTextStyle(14);
const captionStyle = _AppTextStyle(12);
const tinyStyle = _AppTextStyle(11);

// The font is tall, so every size has a set line height, split evenly above and below the letters.
class _AppTextStyle extends TextStyle {
  const _AppTextStyle(double size, [FontWeight weight = FontWeight.w500])
    : super(
        fontFamily: appFont,
        fontSize: size,
        fontWeight: weight,
        height: 1.25,
        leadingDistribution: TextLeadingDistribution.even,
      );
}
