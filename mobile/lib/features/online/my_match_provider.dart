import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/router.dart';

// The online game this phone is in, for Home. Asked again each time Home comes back on top.
final myMatchProvider = FutureProvider<OpenMatch?>((providerRef) async {
  final router = providerRef.watch(routerProvider).routerDelegate;
  void askAgain() {
    final screens = router.currentConfiguration;
    if (screens.isNotEmpty &&
        screens.last.matchedLocation == AppRoute.home.path) {
      providerRef.invalidateSelf();
    }
  }

  router.addListener(askAgain);
  providerRef.onDispose(() => router.removeListener(askAgain));
  try {
    return await currentMatch();
  } on ApiError {
    return null;
  }
});
