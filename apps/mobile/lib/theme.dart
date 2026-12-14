// App theme from docs/design/system.md: one bundled family, Anek Latin, on baingani felt. Sizes 16 body, 20 actions, 20 turn label, 28 headings; the title runs wide and heavy.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'board/homes.dart';

const String fontFamily = 'Anek Latin';

/// Anek's narrowest comfortable width, used when large text would otherwise clip a line.
const double condensedWidth = 75;

/// Anek's wide width, for the title and headings.
const double wideWidth = 125;

/// Adds the bundled font's licence to the app's licence page.
void registerFontLicence() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Anek Latin'], text);
  });
}

ThemeData ludoTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: BoardColours.felt, brightness: Brightness.dark).copyWith(
    surface: BoardColours.felt,
    onSurface: BoardColours.surface,
    onSurfaceVariant: BoardColours.thread,
    primary: BoardColours.surface,
    onPrimary: BoardColours.ink,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: fontFamily,
    // Transparent, so the felt drawn once under every screen (see [Felt]) shows through.
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 16),
      labelLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      headlineSmall: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        fontVariations: [FontVariation.weight(800), FontVariation.width(112)],
      ),
    ),
  );
}
