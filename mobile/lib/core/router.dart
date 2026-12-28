import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/features/home/home_screen.dart';

final routerProvider = Provider<GoRouter>((providerRef) {
  final router = GoRouter(
    initialLocation: AppRoute.home.path,
    // Another app can start this one with an address of its choice. The app always opens on Home, and an address it does not know goes there too.
    overridePlatformDefaultLocation: true,
    onException: (_, _, router) => router.go(AppRoute.home.path),
    routes: [
      GoRoute(
        path: AppRoute.home.path,
        name: AppRoute.home.name,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
  providerRef.onDispose(router.dispose);
  return router;
});
