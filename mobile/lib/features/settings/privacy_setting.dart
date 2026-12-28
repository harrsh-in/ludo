import 'package:ludo/core/layout.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/web_address.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/settings/setting_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

// The page of web/public/privacy.html. Google Play asks for a way to it from inside the app.
final privacyPolicyPage = Uri.https(webHost, '/privacy');
const openFailedMessage = 'Could not open the page.';

class PrivacySetting extends StatelessWidget {
  const PrivacySetting({super.key});

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var isOpen = false;
    try {
      isOpen = await launchUrl(
        privacyPolicyPage,
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      // Told below, like a phone that says no.
    }
    if (!isOpen) tell(messenger, openFailedMessage);
  }

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: () => _open(context),
    child: const SettingRow(
      'Privacy policy',
      trailing: Icon(Icons.open_in_new, size: smallIconSize),
    ),
  );
}
