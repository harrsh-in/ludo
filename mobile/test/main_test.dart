import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/router.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/main.dart' as app;
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('opens on Home and follows the theme of the phone', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();
    final home = tester.element(find.byType(HomeScreen));
    expect(find.text(appName), findsOneWidget);
    expect(home.colors.background, AppColors.light.background);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();
    expect(home.colors.background, AppColors.dark.background);

    // An address it does not know.
    ProviderScope.containerOf(home).read(routerProvider).go('/unknown');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
