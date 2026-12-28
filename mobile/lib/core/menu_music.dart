import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/router.dart';
import 'package:ludo/core/sounds.dart';

// Whether the die of the game on screen has been rolled. The music is over from then on.
final isGameUnderWay = ValueNotifier(false);

// The music of the time before a game (user choice): on while the app is in sight, in every place but Settings, until the die is rolled.
final menuMusicProvider = Provider<void>((providerRef) {
  final router = providerRef.watch(routerProvider).routerDelegate;
  var isHidden = false;
  void update() {
    final screens = router.currentConfiguration;
    soundPlayer.playMusic(
      isOn:
          !isHidden &&
          soundSwitch.isOn &&
          !isGameUnderWay.value &&
          // Empty until the first screen opens.
          screens.isNotEmpty &&
          screens.last.matchedLocation != AppRoute.settings.path,
    );
  }

  final lifecycle = AppLifecycleListener(
    onHide: () {
      isHidden = true;
      update();
    },
    onShow: () {
      isHidden = false;
      update();
    },
  );
  final changes = Listenable.merge([router, isGameUnderWay])
    ..addListener(update);
  providerRef.onDispose(() {
    changes.removeListener(update);
    lifecycle.dispose();
  });
});
