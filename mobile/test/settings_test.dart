import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/online/play_games.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:ludo/features/settings/play_games_setting.dart';
import 'package:ludo/features/settings/privacy_setting.dart';
import 'package:ludo/features/settings/settings_screen.dart';
import 'package:ludo/features/settings/switch_setting.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'app_harness.dart';
import 'failing_storage.dart';

// The browser of the phone. It opens a page, refuses it, or fails.
class _FakeBrowser extends UrlLauncherPlatform {
  final opened = <String>[];
  var opens = true;
  var fails = false;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    if (fails) throw PlatformException(code: 'open');
    opened.add(url);
    return opens;
  }
}

void main() {
  setUp(() => useStorage(savedName));

  Future<void> openSettings(WidgetTester tester) async {
    await startApp(tester);
    await tap(tester, find.byTooltip('Settings'));
  }

  Finder switchOf(String label) => find.widgetWithText(SwitchSetting, label);

  // So the next message is not the one still on screen.
  Future<void> dismissMessage(WidgetTester tester) async {
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
  }

  Color background(WidgetTester tester) =>
      tester.element(find.byType(SettingsScreen)).colors.background;

  testWidgets('the settings stand in three groups', (tester) async {
    await openSettings(tester);
    expect(find.byType(Panel), findsNWidgets(3));
  });

  testWidgets('the name is changed here, not on Home', (tester) async {
    await startApp(tester);
    await tap(tester, find.text('Kabir'));
    expect(find.byType(TextField), findsNothing);

    await tap(tester, find.byTooltip('Settings'));
    await tap(tester, find.text('Kabir'));
    await tester.enterText(find.byType(TextField), 'Navya');
    await tester.pump();
    await tap(tester, find.text('Save name'));
    expect(find.text('Navya'), findsOneWidget);

    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Navya'), findsOneWidget);
    expect(await SharedPreferencesAsync().getString('player_name'), 'Navya');
  });

  testWidgets('the theme chosen wins over the phone and stays', (tester) async {
    await openSettings(tester);
    expect(background(tester), AppColors.light.background);
    await tap(tester, find.text('Dark'));
    expect(background(tester), AppColors.dark.background);

    await tester.pumpWidget(const SizedBox());
    await openSettings(tester);
    expect(background(tester), AppColors.dark.background);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tap(tester, find.text('Light'));
    expect(background(tester), AppColors.light.background);
  });

  testWidgets('vibration can be turned off and stays off', (tester) async {
    final vibrations = recordVibrations(tester);
    await openSettings(tester);
    await tap(tester, switchOf('Vibration'));
    vibrations.clear();
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.byTooltip('How to play'));
    expect(vibrations, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await openSettings(tester);
    expect(vibrations, isEmpty);
    await tap(tester, switchOf('Vibration'));
    expect(vibrations, hasLength(1));
  });

  testWidgets('every tap vibrates once, and none with vibration off', (
    tester,
  ) async {
    for (final isOn in [true, false]) {
      useStorage({...savedName, 'haptic_feedback': isOn});
      final vibrations = recordVibrations(tester);
      await startApp(tester);
      for (final target in [
        find.text('Play Now'),
        find.bySemanticsLabel('Choose color'),
        find.text('Yellow'),
        find.byType(Switch).first,
        find.byType(Switch).first,
        find.text('Start Game'),
        find.byTooltip('How to play'),
      ]) {
        vibrations.clear();
        await tap(tester, target);
        expect(vibrations, hasLength(isOn ? 1 : 0), reason: '$target');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('sound can be turned off and stays off', (tester) async {
    await openSettings(tester);
    await tap(tester, switchOf('Sound'));
    expect(playedSounds, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await openSettings(tester);
    // Turning it on is heard.
    await tap(tester, switchOf('Sound'));
    expect(playedSounds, [Sound.move]);

    // The switch itself takes a tap, as the whole row does.
    await tap(
      tester,
      find.descendant(of: switchOf('Sound'), matching: find.byType(Switch)),
    );
    expect(soundSwitch.isOn, isFalse);
  });

  testWidgets('the privacy policy opens, or says that it cannot', (
    tester,
  ) async {
    final browser = _FakeBrowser();
    UrlLauncherPlatform.instance = browser;
    await openSettings(tester);
    await tester.ensureVisible(find.text('Privacy policy'));
    await tap(tester, find.text('Privacy policy'));
    expect(browser.opened, ['$privacyPolicyPage']);
    expect(find.text(openFailedMessage), findsNothing);

    browser.opens = false;
    await tap(tester, find.text('Privacy policy'));
    expect(find.text(openFailedMessage), findsOneWidget);
    await dismissMessage(tester);

    browser.fails = true;
    await tap(tester, find.text('Privacy policy'));
    expect(find.text(openFailedMessage), findsOneWidget);
  });

  testWidgets('Play Games sign in is offered only while signed out', (
    tester,
  ) async {
    final row = find.text('Sign in with Play Games');
    var isSignedIn = false;
    // Google's screen is closed the first time.
    final names = <String?>[null, 'Rohan'];
    await startApp(tester);
    isPlayGamesSignedIn = () async => isSignedIn;
    askPlayGamesName = () async {
      final name = names.removeAt(0);
      isSignedIn = name != null;
      return name;
    };
    await tap(tester, find.byTooltip('Settings'));

    await tester.ensureVisible(row);
    await tap(tester, row);
    expect(find.text(signInFailedMessage), findsOneWidget);
    await dismissMessage(tester);

    await tap(tester, row);
    expect(find.text(signedInMessage), findsOneWidget);
    expect(row, findsNothing);
  });

  testWidgets('a setting that cannot be saved says so and stays', (
    tester,
  ) async {
    await openSettings(tester);
    useFailingStorage();
    for (final setting in [switchOf('Sound'), find.text('Dark')]) {
      await tap(tester, setting);
      expect(find.text(saveFailedMessage), findsOneWidget);
      await dismissMessage(tester);
    }
    expect(soundSwitch.isOn, isTrue);
    expect(background(tester), AppColors.light.background);
  });
}
