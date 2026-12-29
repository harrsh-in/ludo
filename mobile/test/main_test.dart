import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/router.dart';
import 'package:ludo/core/widgets/banner_ad_slot.dart';
import 'package:ludo/core/widgets/color_choice.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'matches.dart';

void main() {
  testWidgets('opens on Home and follows the theme of the phone', (
    tester,
  ) async {
    useStorage(savedName);
    // The change of theme fades, which takes animations.
    await startApp(tester, isStill: false);
    final home = tester.element(find.byType(HomeScreen));
    expect(home.colors.background, AppColors.light.background);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();
    expect(home.colors.background, AppColors.dark.background);

    final router = ProviderScope.containerOf(home).read(routerProvider);
    // Addresses it does not know.
    router.go('/unknown');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    // Only the first start asks for the name.
    router.go('/welcome');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('draws behind the system bars, and stays clear of them', (
    tester,
  ) async {
    // A phone in light mode with the app in dark, and a navigation bar.
    useStorage({...savedName, 'theme_mode': 'dark'});
    await startApp(tester);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 48);
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(BannerAdSlot)).bottom, 640 - 48);
    final bars = SystemChrome.latestStyle;
    expect(bars?.statusBarIconBrightness, Brightness.light);
    expect(bars?.systemNavigationBarIconBrightness, Brightness.light);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    // The first start.
    useStorage();
    await startApp(tester, screen: const Size(320, 480));
    await tester.enterText(find.byType(TextField), 'Kabir Kiara Ro');
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tap(tester, find.byType(FilledButton));

    // Home, Settings, New Game and the sheets. An overflow fails the test by itself.
    await tap(tester, find.byTooltip('How to play'));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Settings'));
    await tap(tester, find.text('Kabir Kiara Ro'));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Privacy policy'));
    await tap(tester, find.byTooltip('Back'));
    await tester.ensureVisible(find.text('Play Now'));
    await tap(tester, find.text('Play Now'));
    await tester.ensureVisible(find.byType(Switch).first);
    await tap(tester, find.byType(Switch).first);
    await tester.ensureVisible(find.bySemanticsLabel('Choose color').first);
    await tap(tester, find.bySemanticsLabel('Choose color').first);
    expect(find.byType(ColorChoice), findsNWidgets(4));
  });

  testWidgets('a saved match fits a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // Four tokens to choose from.
    useStorage(savedGame(matchOf(die: 6)));
    await startApp(tester, screen: const Size(320, 480));

    await tester.ensureVisible(find.byTooltip('Continue'));
    await tap(tester, find.byTooltip('Continue'));
    await tap(tester, find.byTooltip('Back'));
    // A dialog scrolls when it does not fit.
    await tester.ensureVisible(find.text('Leave'));
    await tap(tester, find.text('Leave'));
    await tester.ensureVisible(find.byTooltip('Quit offline game'));
    await tap(tester, find.byTooltip('Quit offline game'));
    await tester.ensureVisible(find.text('Quit'));
    await tap(tester, find.text('Quit'));
    expect(find.byTooltip('Continue'), findsNothing);
  });
}
