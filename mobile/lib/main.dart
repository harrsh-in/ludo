import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/app_theme.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/router.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read before the first frame, so Home never flashes before the name screen.
  final (name, match, _) = await (
    readPlayerName(),
    readSavedMatch(),
    loadHaptics(),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [
        playerNameProvider.overrideWith(() => PlayerName(name)),
        savedMatchProvider.overrideWith(() => SavedMatch(match)),
      ],
      child: const LudoApp(),
    ),
  );
}

class LudoApp extends ConsumerWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    return MaterialApp.router(
      title: appName,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      routerConfig: widgetRef.watch(routerProvider),
    );
  }
}
