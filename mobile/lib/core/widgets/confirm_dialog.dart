import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:material_ui/material_ui.dart';

const leaveQuestion = 'Leave the game?';

// A question before the player leaves or loses something, on a thick card. False unless [confirmLabel] is tapped.
Future<bool> askToConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async =>
    await askToChoose(
      context,
      title: title,
      message: message,
      actions: [confirmLabel],
    ) ==
    0;

// The same card with more than one thing to do. The first stands out. It gives the index of the one tapped, or null for Cancel.
Future<int?> askToChoose(
  BuildContext context, {
  required String title,
  required String message,
  required List<String> actions,
}) => showDialog<int>(
  context: context,
  builder: (dialogContext) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    child: DecoratedBox(
      decoration: outlinedBox(dialogContext.colors),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(space20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: space12,
          children: [
            Semantics(
              namesRoute: true,
              child: Text(
                title,
                style: headingStyle,
                textAlign: TextAlign.center,
              ),
            ),
            Text(message, style: rowStyle, textAlign: TextAlign.center),
            for (final (index, action) in actions.indexed)
              MainButton(
                action,
                secondary: index > 0,
                onPressed: () => Navigator.pop(dialogContext, index),
              ),
            MainButton(
              'Cancel',
              secondary: true,
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        ),
      ),
    ),
  ),
);
