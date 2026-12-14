import 'package:material_ui/material_ui.dart';

import 'match/offline_screen.dart';
import 'theme.dart';

void main() {
  registerFontLicence();
  runApp(const LudoApp());
}

class LudoApp extends StatelessWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Ludo', theme: ludoTheme(), home: const OfflineMatchScreen());
  }
}
