import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// A question before the player leaves or loses something. False unless [confirmLabel] is tapped.
Future<bool> askToConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title, style: dialogTitleStyle),
        content: Text(message, style: rowStyle),
        actions: [
          for (final (label, answer) in [
            ('Cancel', false),
            (confirmLabel, true),
          ])
            TextButton(
              onPressed: withHaptic(() => Navigator.pop(dialogContext, answer)),
              child: Text(label),
            ),
        ],
      ),
    ) ??
    false;
