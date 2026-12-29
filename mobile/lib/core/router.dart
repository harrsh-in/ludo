import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/broken_link_guard.dart';
import 'package:ludo/core/online/game_code.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/top_screen.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/game/local_game.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/new_game/new_game_screen.dart';
import 'package:ludo/features/online/match_screen.dart';
import 'package:ludo/features/online/online_screen.dart';
import 'package:ludo/features/settings/settings_screen.dart';
import 'package:ludo/features/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';

// The address that waits behind the name screen.
const _from = 'from';

final routerProvider = Provider<GoRouter>((providerRef) {
  final binding = WidgetsBinding.instance;
  final start = Uri.parse(binding.platformDispatcher.defaultRouteName);
  final router = GoRouter(
    // Another app can start this one with an address of its choice. The app opens on Home, unless the address is a full one that can be read, as a link is: the redirect checks that one.
    initialLocation: start.hasScheme && isReadable(start)
        ? '$start'
        : AppRoute.home.path,
    overridePlatformDefaultLocation: true,
    onException: (_, _, router) => router.go(AppRoute.home.path),
    redirect: (_, state) {
      // Of the full addresses, only a link to a game gets past.
      final code = state.pathParameters[codeParameter];
      if (code == null ? state.uri.hasScheme : !isGameCode(code)) {
        return AppRoute.home.path;
      }
      final isWelcome = state.matchedLocation == AppRoute.welcome.path;
      // Nothing opens before the profile has a name. A link waits for it.
      if (providerRef.read(playerNameProvider) == null) {
        return isWelcome
            ? null
            : state.namedLocation(
                AppRoute.welcome.name,
                queryParameters: {_from: state.matchedLocation},
              );
      }
      return isWelcome
          ? state.uri.queryParameters[_from] ?? AppRoute.home.path
          : null;
    },
    routes: [
      GoRoute(
        path: AppRoute.home.path,
        name: AppRoute.home.name,
        builder: (context, state) => const HomeScreen(),
        // Under Home, so Back from a link goes there.
        routes: [
          GoRoute(
            path: AppRoute.join.path,
            name: AppRoute.join.name,
            builder: (context, state) =>
                OnlineScreen(code: state.pathParameters[codeParameter]),
          ),
        ],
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
        // A game set up on New Game comes with the address, and the saved one without.
        builder: (context, state) => ProviderScope(
          overrides: [
            gameProvider.overrideWith(
              () => LocalGame(switch (state.extra) {
                final LudoMatch match => match,
                _ => null,
              }),
            ),
          ],
          child: const GameScreen(),
        ),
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
            MatchScreen(state.pathParameters[matchParameter] ?? ''),
      ),
    ],
  );
  final guard = BrokenLinkGuard(() => router.go(AppRoute.home.path));
  binding.addObserver(guard);
  final topScreen = providerRef.watch(topScreenProvider);
  void tellTopScreen() => topScreen.value =
      router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation;
  router.routerDelegate.addListener(tellTopScreen);
  providerRef.onDispose(() {
    binding.removeObserver(guard);
    router.routerDelegate.removeListener(tellTopScreen);
    router.dispose();
  });
  return router;
});
