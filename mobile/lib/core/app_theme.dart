import 'package:flutter/services.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// Clear system bars with icons that read on the theme of the app, whatever the phone's own theme is.
SystemUiOverlayStyle systemBarsStyle(Brightness brightness) {
  final icons = brightness == Brightness.light
      ? Brightness.dark
      : Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: brightness,
    statusBarIconBrightness: icons,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
  );
}

ThemeData appTheme(Brightness brightness) {
  final colors = AppColors.of(brightness);
  return ThemeData(
    extensions: [colors],
    fontFamily: appFont,
    // No tap ripple anywhere in the app (user rule).
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    // The sheet draws its own card (show_app_sheet.dart).
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    // Not fromSeed: it would add its own tints. Every accent role is the highlight; containers are neutral.
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.highlight,
      onPrimary: colors.onHighlight,
      secondary: colors.highlight,
      onSecondary: colors.onHighlight,
      tertiary: colors.highlight,
      onTertiary: colors.onHighlight,
      error: colors.error,
      onError: colors.surface,
      primaryContainer: colors.subtle,
      onPrimaryContainer: colors.text,
      secondaryContainer: colors.subtle,
      onSecondaryContainer: colors.text,
      tertiaryContainer: colors.subtle,
      onTertiaryContainer: colors.text,
      errorContainer: colors.subtle,
      onErrorContainer: colors.text,
      inversePrimary: colors.highlight,
      surface: colors.background,
      surfaceContainer: colors.background,
      surfaceContainerLow: colors.surface,
      surfaceContainerHigh: colors.surface,
      surfaceTint: Colors.transparent,
      onSurface: colors.text,
      onSurfaceVariant: colors.text,
      outline: colors.border,
      outlineVariant: colors.subtle,
    ),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: colors.background,
      toolbarHeight: appBarHeight,
      titleSpacing: space8,
      // With the space inside a tap area, the last icon tile stands [sidePadding] from the edge.
      actionsPadding: const EdgeInsets.only(
        right: sidePadding - (tapTargetSize - iconTileSize) / 2,
      ),
      systemOverlayStyle: systemBarsStyle(brightness),
      titleTextStyle: titleStyle.copyWith(color: colors.text),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: InputBorder.none,
      isCollapsed: true,
      hintStyle: TextStyle(color: colors.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(buttonHeight),
        shape: const RoundedRectangleBorder(borderRadius: corners),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: space12),
        textStyle: panelStyle,
        disabledBackgroundColor: colors.subtle,
        disabledForegroundColor: colors.muted,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(buttonHeight),
        shape: const RoundedRectangleBorder(borderRadius: corners),
        padding: const EdgeInsets.symmetric(horizontal: space12),
        textStyle: panelStyle,
        foregroundColor: colors.text,
        backgroundColor: colors.surface,
        side: BorderSide(color: colors.border, width: boldOutlineWidth),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        foregroundColor: colors.text,
        selectedForegroundColor: colors.onHighlight,
        selectedBackgroundColor: colors.highlight,
        side: BorderSide(color: colors.border, width: boldOutlineWidth),
        shape: const RoundedRectangleBorder(borderRadius: corners),
        textStyle: rowStyle,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        backgroundColor: colors.subtle,
        disabledForegroundColor: colors.faint,
        fixedSize: const Size.square(iconTileSize),
        iconSize: largeIconSize,
        padding: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: corners),
      ),
    ),
    // A check or a cross on the thumb, so on and off are not told by color alone.
    switchTheme: SwitchThemeData(
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Icon(Icons.check, color: colors.highlight)
            : Icon(Icons.close, color: colors.surface),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: corners,
        side: BorderSide(color: colors.border, width: boldOutlineWidth),
      ),
      contentTextStyle: rowStyle.copyWith(color: colors.text),
      actionTextColor: colors.text,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: colors.text, borderRadius: corners),
    ),
  );
}
