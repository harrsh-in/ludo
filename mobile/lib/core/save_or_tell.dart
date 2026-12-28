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

// [message] in a snackbar, in place of the one on screen.
void tell(ScaffoldMessengerState messenger, String message) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));
