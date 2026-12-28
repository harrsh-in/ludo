import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/new_game/new_game_screen.dart';
import 'package:ludo/features/online/match_screen.dart';
import 'package:ludo/features/online/online_screen.dart';
import 'package:ludo/features/settings/settings_screen.dart';
import 'package:ludo/features/welcome/welcome_screen.dart';

final routerProvider = Provider<GoRouter>((providerRef) {
  final router = GoRouter(
    initialLocation: AppRoute.home.path,
    // Another app can start this one with an address of its choice. The app always opens on Home, and an address it does not know goes there too.
    overridePlatformDefaultLocation: true,
    onException: (_, _, router) => router.go(AppRoute.home.path),
    // Nothing opens before the profile has a name.
    redirect: (_, state) {
      if (providerRef.read(playerNameProvider) == null) {
        return AppRoute.welcome.path;
      }
      return state.matchedLocation == AppRoute.welcome.path
          ? AppRoute.home.path
          : null;
    },
    routes: [
      GoRoute(
        path: AppRoute.home.path,
        name: AppRoute.home.name,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoute.welcome.path,
        name: AppRoute.welcome.name,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoute.newGame.path,
        name: AppRoute.newGame.name,
        builder: (context, state) => const NewGameScreen(),
      ),
      GoRoute(
        path: AppRoute.game.path,
        name: AppRoute.game.name,
        builder: (context, state) => const GameScreen(),
      ),
      GoRoute(
        path: AppRoute.settings.path,
        name: AppRoute.settings.name,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoute.online.path,
        name: AppRoute.online.name,
        builder: (context, state) => const OnlineScreen(),
      ),
      GoRoute(
        path: AppRoute.onlineMatch.path,
        name: AppRoute.onlineMatch.name,
        builder: (context, state) =>
            MatchScreen(state.pathParameters['matchId'] ?? ''),
      ),
    ],
  );
  providerRef.onDispose(router.dispose);
  return router;
});
