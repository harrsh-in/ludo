import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// Every bottom sheet of the app: a thick card with a grip and a [title]. It is as tall as it needs, clear of the status bar and the keyboard, and it scrolls only when it does not fit.
Future<void> showAppSheet(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheetContext) {
    final colors = sheetContext.colors;
    return DecoratedBox(
      decoration: outlinedBox(colors).copyWith(borderRadius: topCorners),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(sidePadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: space12,
              children: [
                // The grip: the sheet can be pulled down.
                Center(
                  child: Container(
                    width: tapTargetSize,
                    height: space4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: corners,
                    ),
                  ),
                ),
                Text(title, style: headingStyle, textAlign: TextAlign.center),
                builder(sheetContext),
              ],
            ),
          ),
        ),
      ),
    );
  },
);
