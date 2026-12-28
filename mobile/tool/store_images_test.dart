// Writes the screenshots and the feature graphic of the Play Store page into docs/store/images, drawn by the real screens of the app. Run from mobile/ on a Mac: flutter test tool/store_images_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/app_theme.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/board_mark.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:ludo/features/new_game/color_choice.dart';
import 'package:material_ui/material_ui.dart';

import '../test/app_harness.dart';
import 'store_art.dart';

const _folder = '../docs/store/images';
// A made-up player: the page is public.
const _player = {'player_name': 'Asha'};
const _names = ['Asha', 'Ravi', 'Meena', 'Kabir'];

// The devices of the Play Console, in logical pixels, with how many screenshots each gets. All are 9:16.
const _devices = [
  (folder: 'phone', size: Size(360, 640), ratio: 3.0, count: 6),
  (folder: 'tablet-7', size: Size(540, 960), ratio: 2.0, count: 4),
  (folder: 'tablet-10', size: Size(720, 1280), ratio: 2.0, count: 4),
];

LudoMatch _match({
  required List<List<int>> tokens,
  List<int?> ranks = const [null, null, null, null],
  int? die,
}) => LudoMatch(
  seats: [
    for (final color in SeatColor.values)
      Seat(
        color: color,
        name: _names[color.index],
        isBot: color != SeatColor.red,
        tokens: tokens[color.index],
        rank: ranks[color.index],
        // For Game Over.
        captures: const [2, 3, 1, 0][color.index],
        sixes: const [5, 6, 4, 3][color.index],
      ),
  ],
  activeSeatIndex: SeatColor.red.index,
  die: die,
);

// Red to pick a token after a 6.
final _midGame = _match(
  die: 6,
  tokens: const [
    [10, 27, 53, -1],
    [5, 33, -1, -1],
    [18, 44, 56, -1],
    [2, -1, -1, -1],
  ],
);

// Red needs a 1 to finish third, which ends the game.
final _lastMove = _match(
  die: 1,
  ranks: const [null, 1, 2, null],
  tokens: const [
    [55, 56, 56, 56],
    [56, 56, 56, 56],
    [56, 56, 56, 56],
    [30, 12, -1, -1],
  ],
);

Map<String, Object> _saved(LudoMatch match) => {
  ..._player,
  'saved_match': jsonEncode(match),
};

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.text('Continue'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}

typedef _Shot = ({
  String name,
  String headline,
  Map<String, Object> storage,
  Future<void> Function(WidgetTester tester) open,
});

// The screenshots, in the order of the store page. Their colors follow the seats round the board.
final _shots = <_Shot>[
  (
    name: 'game',
    headline: 'Roll, move and\ncut your friends',
    storage: _saved(_midGame),
    open: _continue,
  ),
  (
    name: 'new-game',
    headline: 'Play with family\nor with bots',
    storage: _player,
    open: (tester) async {
      await tap(tester, find.text('Play Now'));
      await tap(tester, find.bySemanticsLabel('Choose color').first);
      await tap(tester, find.byType(ColorChoice).first);
    },
  ),
  (
    name: 'game-dark',
    headline: 'Easy on the eyes\nat night',
    storage: {..._saved(_midGame), 'theme_mode': 'dark'},
    open: _continue,
  ),
  (
    name: 'game-over',
    headline: 'Race all four\ntokens home',
    storage: _saved(_lastMove),
    open: (tester) async {
      await _continue(tester);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
    },
  ),
  (
    name: 'home',
    headline: 'Works with\nno internet',
    storage: _player,
    open: (tester) async {},
  ),
  (
    name: 'settings',
    headline: 'Set it up\nyour way',
    storage: _player,
    open: (tester) => tap(tester, find.byTooltip('Settings')),
  ),
];

// What is on the test screen, [size] of it from the top left.
Future<ui.Image> _capture(WidgetTester tester, Size size, double ratio) {
  final layer = tester.binding.renderViews.first.debugLayer;
  return (layer as OffsetLayer).toImage(Offset.zero & size, pixelRatio: ratio);
}

// [image] as a JPEG: Play takes no transparency.
Future<void> _write(ui.Image image, String path) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final picture = File('build/store_image.png')
    ..writeAsBytesSync(bytes?.buffer.asUint8List() ?? const []);
  final target = File('$_folder/$path.jpg')..parent.createSync(recursive: true);
  final result = await Process.run('sips', [
    ...['-s', 'format', 'jpeg', '-s', 'formatOptions', 'best'],
    picture.path,
    ...['--out', target.path],
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  picture.deleteSync();
}

// Tests draw no real text or icons until the fonts are loaded.
Future<void> _loadFonts() async {
  for (final (family, asset) in const [
    (appFont, 'assets/fonts/Baloo2.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('screenshots', (tester) async {
    debugDisableShadows = false;
    // As in a release build.
    WidgetsApp.debugAllowBannerOverride = false;
    for (final device in _devices) {
      for (final (index, shot) in _shots.take(device.count).indexed) {
        useStorage(shot.storage);
        // Taller by the banner strip, which the picture then leaves out.
        await startApp(
          tester,
          screen: Size(device.size.width, device.size.height + bannerHeight),
        );
        await shot.open(tester);
        await tester.runAsync(() async {
          final screen = await _capture(tester, device.size, device.ratio);
          final color = SeatColor.values[index % SeatColor.values.length];
          await _write(
            await drawPoster(
              screen: screen,
              headline: shot.headline,
              color: color,
              face: 6 - index,
              ratio: device.size.width * device.ratio / posterSize.width,
            ),
            '${device.folder}/${index + 1}-${shot.name}',
          );
          screen.dispose();
        });
        await tester.pumpWidget(const SizedBox());
      }
    }
    debugDisableShadows = true;
  });

  testWidgets('feature graphic', (tester) async {
    debugDisableShadows = false;
    const size = Size(512, 250);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const color = SeatColor.blue;
    final ink = inkOn(color);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        home: CustomPaint(
          painter: const StoreBackdrop(
            color,
            track: Offset(442, 125),
            angle: -pi * 0.36,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                const SizedBox(width: space24 * 1.5),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appName,
                        style: displayStyle.copyWith(fontSize: 92, color: ink),
                      ),
                      Text(
                        'Offline, for 1 to 4 players',
                        style: headingStyle.copyWith(color: ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  width: 196,
                  child: FittedBox(
                    child: BoardMark(
                      die: DieView(value: 6, rollTime: null, size: dieSize),
                    ),
                  ),
                ),
                const SizedBox(width: space24 * 1.5),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () async => _write(await _capture(tester, size, 2), 'feature-graphic'),
    );
    debugDisableShadows = true;
  });
}
