// What docs/LUDO_UI_SPEC.md fixes for the screens. Its tables are read from the file, so a word or color lives in one place.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/widgets/banner_ad_slot.dart';
import 'package:ludo/core/widgets/die_view.dart';
import 'package:ludo/core/widgets/rank_badge.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fake_server.dart';
import 'game_finders.dart';
import 'matches.dart';

// The rows of the first table under [heading] of the UI spec, without its header.
List<List<String>> _table(String heading) {
  final spec = File('../docs/LUDO_UI_SPEC.md').readAsStringSync();
  return [
    for (final line
        in spec
            .substring(spec.indexOf(heading))
            .split('\n')
            .skipWhile((line) => !line.startsWith('|'))
            .takeWhile((line) => line.startsWith('|'))
            .skip(2))
      [for (final cell in line.split('|').skip(1)) cell.trim()]..removeLast(),
  ];
}

String _bare(String cell) => cell.replaceAll(RegExp('[`"]'), '');

// A game of long names: wide letters, emoji and right to left.
final _longNames = matchOf(
  names: {
    red: 'Wwwwwwwwwwwwww',
    green: '👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦',
    yellow: 'שלום עולם שלום',
    blue: 'मोहनलाल शर्मा',
  },
  bots: {blue},
  tokens: {
    red: [5, 5, 5, 5],
    green: [56, 56, 56, 56],
  },
  ranks: {green: 1},
);

// The banner is at the bottom, and nothing to tap comes closer than 12dp.
void _expectBannerClear(WidgetTester tester, Size screen, String where) {
  final banner = find.byType(BannerAdSlot);
  expect(banner, findsOneWidget, reason: where);
  final rect = tester.getRect(banner);
  expect(rect.height, 56, reason: where);
  expect(rect.bottom, screen.height, reason: where);
  final controls = find.byWidgetPredicate(
    (widget) =>
        widget is ButtonStyleButton ||
        widget is Switch ||
        widget is Tappable ||
        widget is TextField,
  );
  expect(controls, findsWidgets, reason: where);
  for (var index = 0; index < controls.evaluate().length; index++) {
    expect(
      tester.getRect(controls.at(index)).bottom,
      lessThanOrEqualTo(rect.top - 12),
      reason: where,
    );
  }
}

// Every letter on screen is Baloo 2, medium or bold.
void _expectOurFont(WidgetTester tester, String where) {
  final styles = [
    for (final text in tester.widgetList<RichText>(find.byType(RichText)))
      // Icons are letters of a font of their own.
      if (text.text.style case final style?
          when style.fontFamily != 'MaterialIcons')
        style,
    for (final field in tester.widgetList<EditableText>(
      find.byType(EditableText),
    ))
      field.style,
  ];
  expect(styles, isNotEmpty, reason: where);
  for (final style in styles) {
    expect(style.fontFamily, 'Baloo 2', reason: where);
    expect(
      style.fontWeight,
      anyOf(FontWeight.w500, FontWeight.w700),
      reason: where,
    );
  }
}

Future<void> _visible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tap(tester, finder);
}

// Every screen, sheet and question of an offline visit, with [check] on each.
Future<void> _visitAll(
  WidgetTester tester,
  Size screen,
  void Function(String where) check,
) async {
  useStorage();
  await startApp(tester, screen: screen);
  check('name screen');

  await tester.pumpWidget(const SizedBox());
  useStorage({...savedGame(_longNames), 'player_name': 'Wwwwwwwwwwwwww'});
  await startApp(tester, screen: screen);
  check('home');
  await _visible(tester, find.byTooltip('How to play'));
  check('how to play');
  await back(tester);
  await _visible(tester, find.byTooltip('Settings'));
  check('settings');
  await _visible(tester, find.text('Wwwwwwwwwwwwww'));
  check('name sheet');
  await back(tester);
  await back(tester);
  await _visible(tester, find.byTooltip('Continue'));
  check('game');
  await _visible(tester, find.byTooltip('Back'));
  check('leave question');
  await _visible(tester, find.text('Leave'));
  await _visible(tester, find.text('New game'));
  check('new game question');
  await _visible(tester, find.text('Start new'));
  check('new game');
  await _visible(tester, find.bySemanticsLabel('Choose color').first);
  check('color sheet');

  await tester.pumpWidget(const SizedBox());
  useStorage(savedGame(lastMove));
  await startApp(tester, screen: screen);
  await _visible(tester, find.byTooltip('Continue'));
  await finishLastMove(tester);
  check('game over');
  await tester.pumpWidget(const SizedBox());
}

void main() {
  test('the board, tokens and die have the colors of the spec', () {
    final colors = {
      for (final [token, value, _] in _table('## 2. Visual System'))
        _bare(token): Color(
          0xFF000000 | int.parse(_bare(value).substring(1), radix: 16),
        ),
    };
    final used = {
      'boardSurface': boardSurface,
      'boardBorder': boardBorder,
      'dieFace': dieFace,
      'dieShade': dieShade,
      'dicePip': dicePip,
      for (final color in SeatColor.values) 'seat${color.label}': color.paint,
    };
    for (final MapEntry(key: token, value: color) in used.entries) {
      expect(color, colors[token], reason: token);
    }
  });

  test('every online failure reads as the spec words it', () {
    const codes = {
      'No network': [ApiError.noNetwork],
      'Wrong code': ['CODE_NOT_FOUND'],
      'Full game': ['MATCH_FULL'],
      'Removed by the host': [ApiError.removed],
      'Opened on another phone': [ApiError.replaced],
      'App too old': [ApiError.updateRequired],
      'Game gone': [ApiError.matchNotFound],
      'Over a limit': [ApiError.tooManyRequests],
      'Another game still open': [ApiError.inAMatch],
      'App not from Google Play': ['INTEGRITY_FAILED'],
      'The app cannot be checked': ['INTEGRITY_UNAVAILABLE'],
      'Played in an emulator of a PC': ['PHONE_ONLY'],
      'An app can see or control the screen': ['RISKY_APP'],
      'An app can draw over the screen': ['OVERLAY_APP'],
      'Play Protect off, not scanned yet, or harmful apps found': [
        'PLAY_PROTECT',
      ],
      'Phone fails the strong security check': ['OLD_SECURITY_UPDATE'],
      'Too many checks of the app': ['TOO_MANY_CHECKS'],
      'Anything else': ['SOMETHING_NEW', ''],
    };
    final rows = _table('### Words');
    expect(rows.map((row) => row.first), codes.keys);
    for (final [situation, words] in rows) {
      for (final code in codes[situation] ?? const <String>[]) {
        expect(onlineWords(code), _bare(words), reason: '$situation: $code');
      }
    }
  });

  group('each question has the words of the spec', () {
    final rows = {
      for (final [situation, title, message, button] in _table('### Pop-ups'))
        _bare(situation): (title, message, button),
    };

    void expectQuestion(
      WidgetTester tester,
      String situation, {
      String? message,
    }) {
      final (title, words, button) = rows[situation] ?? ('', '', '');
      expect(find.text(title), findsOneWidget, reason: situation);
      expect(find.text(message ?? words), findsOneWidget, reason: situation);
      // Two full width buttons, the action on top.
      final action = tester.getRect(find.widgetWithText(FilledButton, button));
      final cancel = tester.getRect(
        find.widgetWithText(OutlinedButton, 'Cancel'),
      );
      expect(cancel.top, greaterThan(action.bottom - 1));
      expect(cancel.width, action.width);
    }

    test('the table has the eight questions', () => expect(rows, hasLength(8)));

    testWidgets('of a game on this phone', (tester) async {
      useStorage(savedGame(matchOf()));
      await startApp(tester);
      await tap(tester, find.byTooltip('Continue'));
      await tap(tester, find.byTooltip('Back'));
      expectQuestion(tester, 'Back in a game, offline');
      await tap(tester, find.text('Leave'));
      await tap(tester, find.byTooltip('Quit offline game'));
      expectQuestion(tester, '× on Home, offline');
      await tap(tester, find.text('Cancel'));
      await tap(tester, find.text('New game'));
      expectQuestion(
        tester,
        'A new game while one is open',
        message: 'Your open game will be quit.',
      );
    });

    testWidgets('of an online game under way', (tester) async {
      final server = await openOnline(tester, turn(matchOf()));
      await tap(tester, find.byTooltip('Back'));
      expectQuestion(tester, 'Back in a game, online');
      await tap(tester, find.text('Leave'));
      await tap(tester, find.byTooltip('Quit online game'));
      expectQuestion(tester, '× on Home, online game under way');
      await tap(tester, find.text('Cancel'));
      await tap(tester, find.text('New game'));
      expectQuestion(
        tester,
        'A new game while one is open',
        message:
            'Your open game will be quit. ${rows['× on Home, online game under way']?.$2}',
      );
      expect(server.requests, isNot(contains('DELETE /matches/current')));
      await closeApp(tester);
    });

    testWidgets('of a lobby, for the host and the others', (tester) async {
      for (final (hostId, situation, isHost) in [
        (me, 'Back in the lobby, host', true),
        (friend, 'Back in the lobby, others', false),
      ]) {
        final server = await openOnline(
          tester,
          lobby(twoPeople, hostId: hostId),
        );
        await tap(tester, find.byTooltip('Back'));
        expectQuestion(tester, situation);
        await tap(tester, find.text('Cancel'));
        await closeApp(tester);

        // The same words from the cross on Home.
        server.answer(
          'GET /matches/current',
          200,
          openMatch(isStarted: false, isHost: isHost),
        );
        await startApp(tester);
        await tap(tester, find.byTooltip('Quit online game'));
        expectQuestion(tester, situation);
        await closeApp(tester);
      }
    });
  });

  testWidgets('Home says what each card holds', (tester) async {
    final server = FakeServer()
      ..answer('GET /matches/current', 200, {'matchId': null});
    useStorage(savedName);
    await startApp(tester);
    for (final words in [
      'On this phone',
      'With friends',
      'Play Now',
      'Play Online',
    ]) {
      expect(find.text(words), findsOneWidget);
    }
    expect(find.text('New game'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    server.answer('GET /matches/current', 200, openMatch(isStarted: false));
    useStorage(savedName, signedIn);
    await startApp(tester);
    expect(find.text('Not started yet'), findsOneWidget);
    expect(find.byTooltip('Continue'), findsOneWidget);
    expect(find.byTooltip('Quit online game'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'New game'), findsOneWidget);
    expect(find.text('Play Online'), findsNothing);
  });

  testWidgets('How to play tells the core rules', (tester) async {
    useStorage(savedName);
    await startApp(tester);
    await tap(tester, find.byTooltip('How to play'));
    for (final rule in ['6', 'safe', 'exact', 'cut', 'roll again', 'Three']) {
      expect(
        find.textContaining(RegExp(rule, caseSensitive: false)),
        findsWidgets,
      );
    }
  });

  testWidgets('every screen has the banner, clear of what takes a tap', (
    tester,
  ) async {
    const screen = Size(360, 800);
    await _visitAll(tester, screen, (where) {
      // A sheet or a question lies over its screen, banner included.
      if (!where.endsWith('sheet') &&
          !where.endsWith('question') &&
          where != 'how to play') {
        _expectBannerClear(tester, screen, where);
      }
    });

    for (final (where, first) in [
      ('lobby', lobby(twoPeople)),
      ('online game', turn(matchOf())),
    ]) {
      await openOnline(tester, first, screen: screen);
      _expectBannerClear(tester, screen, where);
      await closeApp(tester);
    }
  });

  testWidgets('all text is Baloo 2, medium or bold', (tester) async {
    await _visitAll(
      tester,
      const Size(360, 800),
      (where) => _expectOurFont(tester, where),
    );
  });

  testWidgets('every screen fits every size, with long names and large text', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final screen in const [
      Size(320, 480),
      Size(320, 568),
      Size(360, 800),
      Size(411, 914),
      Size(600, 960),
      Size(800, 1280),
      Size(640, 360),
    ]) {
      for (final (textScale, brightness) in const [
        (1.0, Brightness.light),
        (2.0, Brightness.dark),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        // An overflow fails the test by itself.
        await _visitAll(tester, screen, (_) {});
      }
    }
  });

  testWidgets('the die box is smaller on a narrow or a short phone', (
    tester,
  ) async {
    for (final (screen, box, die) in const [
      (Size(320, 568), 48.0, 32.0),
      (Size(360, 800), 48.0, 32.0),
      (Size(361, 800), 60.0, 40.0),
      (Size(411, 914), 60.0, 40.0),
      (Size(411, 600), 48.0, 32.0),
    ]) {
      useStorage(savedGame(matchOf()));
      await startApp(tester, screen: screen);
      await tap(tester, find.byTooltip('Continue'));
      final view = find.byType(DieView);
      expect(tester.getSize(view), Size.square(die), reason: '$screen');
      expect(
        tester.getSize(
          find.ancestor(of: view, matching: find.byType(AnimatedContainer)),
        ),
        Size.square(box),
        reason: '$screen',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the winner has the trophy, and each place one row', (
    tester,
  ) async {
    useStorage(savedGame(lastMove));
    await startApp(tester);
    await tap(tester, find.byTooltip('Continue'));
    await finishLastMove(tester);
    final trophy = find.byIcon(Icons.emoji_events_outlined);
    expect(trophy, findsOneWidget);
    expect(find.byType(RankBadge), findsNWidgets(4));
    // Green won.
    expect(
      tester.getCenter(trophy).dy,
      closeTo(tester.getCenter(find.text('Green')).dy, tapTargetSize / 2),
    );
  });

  testWidgets('each yard has its name, upper ones on top, lower below', (
    tester,
  ) async {
    useStorage(savedGame(matchOf()));
    await startApp(tester);
    await tap(tester, find.byTooltip('Continue'));
    final middle = tester.getCenter(panel(red)).dy;
    final end = tester.getCenter(panel(blue)).dy;
    for (final (color, isUpper) in [
      (SeatColor.red, true),
      (SeatColor.green, true),
      (SeatColor.yellow, false),
      (SeatColor.blue, false),
    ]) {
      final name = tester.getCenter(find.text(color.label)).dy;
      expect(name - middle < end - name, isUpper, reason: color.label);
    }
  });
}
