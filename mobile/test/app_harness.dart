import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/online/play_games.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/main.dart' as app;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const savedName = {'player_name': 'Kabir'};

// What the app asked the speaker to play, since it started.
final playedSounds = <Sound>[];
// How long the last of them was asked to last.
Duration? playedLength;
// Whether the music is on now.
var isMusicOn = false;

class _SilentSpeaker extends SoundPlayer {
  @override
  Future<void> load() async {}

  @override
  void play(Sound sound, {Duration? length}) {
    playedSounds.add(sound);
    playedLength = length;
  }

  @override
  void playMusic({required bool isOn}) => isMusicOn = isOn;
}

// A phone with a match to resume.
Map<String, Object> savedGame(LudoMatch match) => {
  ...savedName,
  'saved_match': jsonEncode(match),
};

// What the phone holds before the app starts, with [secrets] in its secure storage.
void useStorage([
  Map<String, Object> saved = const {},
  Map<String, String> secrets = const {},
]) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(saved);
  FlutterSecureStorage.setMockInitialValues({...secrets});
}

// A small phone with its status bar, unless a test needs another screen. Animations are off unless a test is about them, as those that ask for a tap never end.
Future<void> startApp(
  WidgetTester tester, {
  Size screen = const Size(360, 640),
  bool isStill = true,
  // What Play Games answers on the first start. No sign in unless given.
  Future<String?>? playGamesName,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: isStill);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view
    ..physicalSize = screen
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24);
  addTearDown(tester.view.reset);
  soundPlayer = _SilentSpeaker();
  askPlayGamesName = () => playGamesName ?? Future.value();
  // So Settings offers no sign in unless a test asks for it.
  isPlayGamesSignedIn = () async => true;
  isMusicOn = false;
  await app.main();
  await tester.pumpAndSettle();
  playedSounds.clear();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

// The Back button or gesture of the phone.
Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

// The first person takes Yellow on New Game.
Future<void> pickYellow(WidgetTester tester) async {
  await tap(tester, find.bySemanticsLabel('Choose color'));
  await tap(tester, find.text('Yellow'));
}

// The saved roll of a game one move from its end moves by itself.
Future<void> finishLastMove(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

// The app going to the background and back, one state at a time.
Future<void> send(WidgetTester tester, List<AppLifecycleState> states) async {
  states.forEach(tester.binding.handleAppLifecycleStateChanged);
  await tester.pump();
}

// The content of the screen on top fits as it is.
void expectNoScroll(WidgetTester tester) {
  final scrollable = find.descendant(
    of: find.byType(SingleChildScrollView).last,
    matching: find.byType(Scrollable),
  );
  expect(
    tester.state<ScrollableState>(scrollable.first).position.maxScrollExtent,
    0,
  );
}

// Every vibration from here on.
List<MethodCall> recordVibrations(WidgetTester tester) {
  final vibrations = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') vibrations.add(call);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return vibrations;
}
