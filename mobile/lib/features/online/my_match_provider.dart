import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/top_screen.dart';

// The online game this phone is in, for Home. Asked again each time Home comes back on top.
final myMatchProvider = FutureProvider<OpenMatch?>((providerRef) async {
  final topScreen = providerRef.watch(topScreenProvider);
  void askAgain() {
    if (topScreen.value == AppRoute.home.path) providerRef.invalidateSelf();
  }

  topScreen.addListener(askAgain);
  providerRef.onDispose(() => topScreen.removeListener(askAgain));
  try {
    return await currentMatch();
  } on ApiError {
    return null;
  }
});
