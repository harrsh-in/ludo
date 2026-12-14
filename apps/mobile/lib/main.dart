import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'match/offline_screen.dart';
import 'motion.dart';
import 'theme.dart';

void main() {
  registerFontLicence();
  runApp(const LudoApp());
}

/// The app's strings plus Material, Cupertino and widgets localizations from material_ui. The generated `AppLocalizations.localizationsDelegates` names flutter_localizations' Material delegate, which is not the one material_ui's widgets read.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

class LudoApp extends StatelessWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ludo',
      theme: ludoTheme(),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: motionBuilder,
      home: const OfflineMatchScreen(),
    );
  }
}
