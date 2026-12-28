import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/dialog_shape.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

ThemeData appTheme(Brightness brightness) {
  final colors = AppColors.of(brightness);
  return ThemeData(
    extensions: [colors],
    // No tap ripple anywhere in the app (user rule).
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: true,
      dragHandleColor: colors.border,
      shape: const RoundedRectangleBorder(borderRadius: topCorners),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: dialogShape(colors),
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
      toolbarHeight: 52,
      titleSpacing: 0,
      titleTextStyle: appBarTitleStyle.copyWith(color: colors.text),
      iconTheme: const IconThemeData(size: mediumIconSize),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: InputBorder.none,
      isCollapsed: true,
      hintStyle: TextStyle(color: colors.muted),
      counterStyle: tinyStyle.copyWith(color: colors.text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        shape: const RoundedRectangleBorder(borderRadius: corners),
        elevation: 0,
        textStyle: rowStyle,
        disabledBackgroundColor: colors.subtle,
        disabledForegroundColor: colors.muted,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.text,
        disabledForegroundColor: colors.faint,
        textStyle: labelStyle,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(disabledForegroundColor: colors.faint),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.highlight,
      foregroundColor: colors.onHighlight,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      disabledElevation: 0,
      shape: const CircleBorder(),
      sizeConstraints: const BoxConstraints.tightFor(
        width: tapTargetSize,
        height: tapTargetSize,
      ),
      iconSize: 22,
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      height: 60,
      backgroundColor: colors.surface,
      indicatorColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    // Selected tab is the text color with a highlight underline. No ripple.
    tabBarTheme: TabBarThemeData(
      labelColor: colors.text,
      unselectedLabelColor: colors.muted,
      labelStyle: rowStyle,
      unselectedLabelStyle: rowStyle,
      indicatorColor: colors.highlight,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: colors.subtle,
      dividerHeight: hairlineWidth,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.surface,
      elevation: 0,
      shape: dialogShape(colors),
      contentTextStyle: rowStyle.copyWith(color: colors.text),
      actionTextColor: colors.text,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: colors.text, borderRadius: corners),
    ),
  );
}
