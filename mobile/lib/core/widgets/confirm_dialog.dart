import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:material_ui/material_ui.dart';

// The three questions about a game, so each has the same words everywhere.

// Back in a game that is kept.
Future<bool> askToLeaveGame(BuildContext context, String message) =>
    askToConfirm(
      context,
      title: 'Leave the game?',
      message: message,
      confirmLabel: 'Leave',
    );

// Before a game is given up.
Future<bool> askToQuit(BuildContext context, String message) => askToConfirm(
  context,
  title: 'Quit this game?',
  message: message,
  confirmLabel: 'Quit',
);

// Before a new game takes the place of the open one. [message] says what that does.
Future<bool> askToStartNew(BuildContext context, [String message = '']) =>
    askToConfirm(
      context,
      title: 'Start a new game?',
      message: 'Your open game will be quit. $message'.trim(),
      confirmLabel: 'Start new',
    );

// A question before the player leaves or loses something, on a thick card. False unless [confirmLabel] is tapped.
Future<bool> askToConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: DecoratedBox(
          decoration: panelBox(dialogContext.colors),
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
                    style: titleStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
                Text(message, style: rowStyle, textAlign: TextAlign.center),
                MainButton(
                  confirmLabel,
                  onPressed: () => Navigator.pop(dialogContext, true),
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
    ) ??
    false;
