// Motion (docs/design/system.md). Screens change without animation. With the phone's "Remove animations" setting on, every change shows at once: no button ripples or fades, and the die and piece animations check [reduceMotion] and skip straight to the end.

import 'package:material_ui/material_ui.dart';

/// Whether the player asked the phone to remove animations.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// MaterialApp.builder: under reduced motion, buttons change at once, with no ripple, highlight fade or shape animation.
Widget motionBuilder(BuildContext context, Widget? child) {
  final content = child ?? const SizedBox.shrink();
  if (!reduceMotion(context)) return content;
  final theme = Theme.of(context);
  const still = ButtonStyle(
    animationDuration: Duration.zero,
    splashFactory: NoSplash.splashFactory,
    overlayColor: WidgetStatePropertyAll(Colors.transparent),
  );
  return Theme(
    data: theme.copyWith(
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      filledButtonTheme: FilledButtonThemeData(style: still.merge(theme.filledButtonTheme.style)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: still.merge(theme.outlinedButtonTheme.style)),
      textButtonTheme: TextButtonThemeData(style: still.merge(theme.textButtonTheme.style)),
    ),
    child: content,
  );
}

/// A screen change with no entrance or exit animation, with or without reduced motion: screens never slide or fade in.
PageRoute<T> stillRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
  pageBuilder: (context, _, _) => builder(context),
  transitionDuration: Duration.zero,
  reverseTransitionDuration: Duration.zero,
);
