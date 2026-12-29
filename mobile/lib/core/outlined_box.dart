import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:material_ui/material_ui.dart';

// What can be typed in or tapped on the screen: a surface with an outline.
BoxDecoration outlinedBox(AppColors colors) => BoxDecoration(
  color: colors.surface,
  borderRadius: corners,
  border: Border.all(color: colors.border, width: boldOutlineWidth),
);
