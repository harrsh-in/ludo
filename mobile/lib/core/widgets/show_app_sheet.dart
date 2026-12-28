import 'package:ludo/core/layout.dart';
import 'package:material_ui/material_ui.dart';

// Every bottom sheet of the app: as tall as it needs, clear of the status bar and the keyboard, and it scrolls only when it does not fit.
Future<void> showAppSheet(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              sidePadding,
              0,
              sidePadding,
              sidePadding,
            ),
            child: builder(sheetContext),
          ),
        ),
      ),
    );
