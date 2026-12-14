// App theme from docs/design/system.md: one bundled family, Anek Latin, on the indigo cloth. Sizes 16 body, 18 actions, 20 turn label, 24 headings.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'board/homes.dart';

const String fontFamily = 'Anek Latin';

/// Anek's narrowest comfortable width, used when large text would otherwise clip a line.
const double condensedWidth = 75;

/// Adds the bundled font's licence to the app's licence page.
void registerFontLicence() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Anek Latin'], text);
  });
}

ThemeData ludoTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: BoardColours.cloth, brightness: Brightness.dark).copyWith(
    surface: BoardColours.cloth,
    onSurface: BoardColours.surface,
    onSurfaceVariant: BoardColours.thread,
    primary: BoardColours.surface,
    onPrimary: BoardColours.ink,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: BoardColours.cloth,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 16),
      labelLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
    ),
  );
}
