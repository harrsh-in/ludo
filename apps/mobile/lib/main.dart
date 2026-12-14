import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'home/home_screen.dart';
import 'lacquer.dart';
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

/// MaterialApp.builder: the felt under every screen, then [motionBuilder].
Widget appBuilder(BuildContext context, Widget? child) => Felt(child: motionBuilder(context, child));

class LudoApp extends StatelessWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ludo',
      theme: ludoTheme(),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: appBuilder,
      home: const HomeScreen(),
    );
  }
}
