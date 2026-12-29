// Pictures every screen and pop-up, light and dark, into build/screens/, to look at after a change of the UI (user rule). A new screen or pop-up gets its picture here. Run from mobile/: flutter test tool/screens_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/online/play_games.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:material_ui/material_ui.dart';

import '../test/app_harness.dart';
import '../test/fake_server.dart';
import '../test/matches.dart';
import 'pictures.dart';

const _phone = Size(360, 640);
const _smallPhone = Size(320, 568);
const _bots = {green, yellow, blue};

final _fresh = matchOf(bots: _bots);
// Red needs a 1 to finish third, which ends the game.
final _lastMove = matchOf(
  die: 1,
  bots: _bots,
  ranks: {green: 1, yellow: 2},
  tokens: {
    red: [55, 56, 56, 56],
    green: [56, 56, 56, 56],
    yellow: [56, 56, 56, 56],
    blue: [30, 12, -1, -1],
  },
);
final _finished = finishedMatch(bots: _bots);

void main() {
  setUpAll(loadFonts);

  for (final brightness in Brightness.values) {
    testWidgets('the screens, ${brightness.name}', (tester) async {
      debugDisableShadows = false;
      // As in a release build.
      WidgetsApp.debugAllowBannerOverride = false;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      var count = 0;
      final folder = Directory('build/screens/${brightness.name}');
      // No picture of an earlier run stays.
      if (folder.existsSync()) folder.deleteSync(recursive: true);

      Future<void> picture(String name, [Size size = _phone]) async {
        count++;
        final number = '$count'.padLeft(2, '0');
        // An image of the app is read from disk, which a test does only when asked to wait.
        await tester.runAsync(() async {
          for (final element in find.byType(Image).evaluate()) {
            if (element.widget case Image(:final image)) {
              await precacheImage(image, element);
            }
          }
        });
        await tester.pump();
        await tester.runAsync(
          () async => writePng(
            await capture(tester, size),
            '${folder.path}/$number-$name.png',
          ),
        );
      }

      // The app anew, with what the server says of the open online game.
      Future<FakeServer> open(
        Map<String, Object> storage, {
        Map<String, Object?>? online,
        Size size = _phone,
      }) async {
        await tester.pumpWidget(const SizedBox());
        final server = FakeServer()
          ..answer('GET /matches/current', 200, online ?? {'matchId': null});
        useStorage(storage, signedIn);
        await startApp(tester, screen: size);
        return server;
      }

      Future<FakeServer> join(Object? first) async {
        await tester.pumpWidget(const SizedBox());
        final server = await openOnline(tester, first);
        await tester.pumpAndSettle();
        return server;
      }

      Future<void> close() => tap(tester, find.text('Cancel'));

      await open({});
      await picture('welcome');

      await open(savedName);
      await picture('home');
      await open(savedGame(_fresh));
      await picture('home-offline');
      await open(savedName, online: openMatch(isStarted: false));
      await picture('home-online-not-started');
      await open(savedGame(_fresh), online: openMatch());
      await picture('home-both');
      await tap(tester, find.byTooltip('Quit offline game'));
      await picture('quit-offline');
      await close();
      await tap(tester, find.byTooltip('Quit online game'));
      await picture('quit-online');
      await open(savedGame(_fresh), online: openMatch(), size: _smallPhone);
      await picture('home-both-small', _smallPhone);

      await open(savedName);
      isPlayGamesSignedIn = () async => false;
      await tap(tester, find.byTooltip('Settings'));
      await picture('settings');
      await tap(tester, find.text('Delete online profile'));
      await picture('delete-profile');
      await close();
      await tap(tester, find.text('Your name'));
      await picture('name-sheet');

      await open(savedGame(_fresh), online: openMatch());
      await tap(tester, find.text('New game').first);
      await picture('start-new-offline');
      await close();
      await tap(tester, find.text('New game').last);
      await picture('start-new-from-home');

      await open(savedName);
      await tap(tester, find.text('Play Now'));
      await picture('new-game');
      await tap(tester, find.bySemanticsLabel('Choose color').first);
      await picture('color-sheet');

      await open(savedGame(_fresh));
      await tap(tester, find.byTooltip('Continue'));
      await picture('game');
      await tap(tester, find.byTooltip('How to play'));
      await picture('rules');
      await tester.tapAt(const Offset(180, 30));
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Back'));
      await picture('leave-offline');

      await open(savedGame(_lastMove));
      await tap(tester, find.byTooltip('Continue'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await picture('game-over');

      var server = await open(savedName);
      await tap(tester, find.text('Play Online'));
      await picture('play-online');
      server
        ..answer('GET /matches/current', 200, openMatch())
        ..refuse('POST /matches', 409, 'IN_A_MATCH');
      await tap(tester, find.text('Create Game'));
      await picture('start-new-online');

      await join(null);
      await picture('connecting');

      await join(
        lobby([person(me, 'Kabir'), person(friend, 'Rohan', color: green)]),
      );
      await picture('lobby-host');
      await tap(tester, find.text('Kabir'));
      await picture('lobby-color');

      await join(lobby(twoPeople, hostId: friend));
      await picture('lobby-guest');
      await tap(tester, find.byTooltip('Back'));
      await picture('quit-lobby-guest');

      server = await join(lobby(twoPeople));
      await tap(tester, find.byTooltip('Remove Rohan'));
      await picture('remove-player');
      await close();
      await tap(tester, find.byTooltip('Back'));
      await picture('quit-lobby-host');
      await close();
      server.socket.say({'type': 'error', 'code': 'IN_A_MATCH', 'message': ''});
      await tester.pumpAndSettle();
      await picture('message');

      await join(turn(matchOf(bots: {yellow, blue}), timeLeftMs: 12000));
      await picture('online-game');
      await tap(tester, find.byTooltip('Remove a player'));
      await picture('remove-sheet');
      await tester.tapAt(const Offset(180, 30));
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Back'));
      await picture('leave-online');

      await join(turn(_finished, phase: TurnPhase.gameOver));
      await picture('online-over-host');
      await join(turn(_finished, phase: TurnPhase.gameOver, hostId: friend));
      await picture('online-over-guest');

      await tester.pumpWidget(const SizedBox());
      debugDisableShadows = true;
    });
  }
}
