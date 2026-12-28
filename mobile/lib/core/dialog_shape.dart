import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:material_ui/material_ui.dart';

// Rounded corners with a hairline, so a dialog stays visible on a canvas of the same colour (light theme).
RoundedRectangleBorder dialogShape(AppColors colors) => RoundedRectangleBorder(
  borderRadius: corners,
  side: BorderSide(color: colors.subtle),
);
