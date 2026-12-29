import 'package:ludo/core/online/online_words.dart';
import 'package:material_ui/material_ui.dart';

const saveFailedMessage = 'Could not save. Try again.';

// Runs [save] and shows a snackbar when it fails, so a lost change is never silent. Returns true when it was saved. Takes the messenger, as the sheet that saves is often closed by then.
Future<bool> saveOrTell(
  ScaffoldMessengerState messenger,
  Future<void> Function() save,
) async {
  try {
    await save();
    return true;
  } on Exception {
    tell(messenger, saveFailedMessage);
    return false;
  }
}

// Runs [action] and says in a snackbar what failed online. Returns true when it was done.
Future<bool> runOrTell(
  ScaffoldMessengerState messenger,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } on Exception catch (error) {
    tell(messenger, failureWords(error));
    return false;
  }
}

// [message] in a snackbar, in place of the one on screen.
void tell(ScaffoldMessengerState messenger, String message) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));
