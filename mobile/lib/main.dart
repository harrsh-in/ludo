import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/app_theme.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/menu_music.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/router.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/theme_choice.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read before the first frame, so Home never flashes before the name screen.
  final (name, match, theme, _, _) = await (
    readPlayerName(),
    readSavedMatch(),
    readThemeChoice(),
    hapticsSwitch.load(),
    soundSwitch.load(),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [
        playerNameProvider.overrideWith(() => PlayerName(name)),
        savedMatchProvider.overrideWith(() => SavedMatch(match)),
        themeChoiceProvider.overrideWith(() => ThemeChoice(theme)),
      ],
      child: const LudoApp(),
    ),
  );
  // Not awaited: the game opens without waiting for the speaker.
  unawaited(soundPlayer.load());
}

class LudoApp extends ConsumerWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    widgetRef.watch(menuMusicProvider);
    return MaterialApp.router(
      title: appName,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: widgetRef.watch(themeChoiceProvider),
      routerConfig: widgetRef.watch(routerProvider),
      // For the screens with no top bar, which would keep the icons of the phone's theme.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsStyle(Theme.of(context).brightness),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
