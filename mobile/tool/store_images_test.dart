// Writes the app icon, and the screenshots and the feature graphic of the Play Store page, drawn by the real screens of the app. Run from mobile/ on a Mac: flutter test tool/store_images_test.dart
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
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/die_painter.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/new_game/bot_names.dart';
import 'package:ludo/features/new_game/color_choice.dart';
import 'package:material_ui/material_ui.dart';

import '../test/app_harness.dart';
import 'solid_art.dart';
import 'store_art.dart';

const _store = '../docs/store';
const _folder = '$_store/images';
const _resources = 'android/app/src/main/res';
// The icon sizes of Android, as pixels for each dp.
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};
// An adaptive icon layer is 108dp, of which the middle 72 is seen. The Play Store icon shows the same.
const _layer = 108.0;
const _seen = 72.0;
// A made-up player: the page is public.
final _player = {'player_name': botNames.first};

// The screen of the phone the screenshots are taken on, 9:16.
const _phone = Size(360, 640);
const _phoneRatio = 3.0;

LudoMatch _match({
  required List<List<int>> tokens,
  List<int?> ranks = const [null, null, null, null],
  int? die,
}) => LudoMatch(
  seats: [
    for (final color in SeatColor.values)
      Seat(
        color: color,
        name: botNames[color.index],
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

Future<File> _writePng(ui.Image image, String path) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes?.buffer.asUint8List() ?? const []);
}

// [image] as a JPEG: Play takes no transparency in these.
Future<void> _write(ui.Image image, String path) async {
  final picture = await _writePng(image, 'build/store_image.png');
  final target = File('$_folder/$path.jpg')..parent.createSync(recursive: true);
  final result = await Process.run('sips', [
    ...['-s', 'format', 'jpeg', '-s', 'formatOptions', 'best'],
    picture.path,
    ...['--out', target.path],
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  picture.deleteSync();
}

// The two layers of the adaptive icon, as they are drawn on its 108dp.
void _iconBackground(Canvas canvas) => paintIconBackground(
  canvas,
  const Rect.fromLTWH(0, 0, _layer, _layer),
  SeatColor.blue.paint,
);

void _iconForeground(Canvas canvas) {
  const inset = (_layer - _seen) / 2;
  canvas
    ..save()
    ..translate(inset, inset);
  const BoardScene().paint(canvas, const Size.square(_seen));
  canvas.restore();
}

// [layers] on a square picture of [pixels] that shows the middle [dp] of the icon.
Future<ui.Image> _icon(
  List<void Function(Canvas canvas)> layers, {
  required int pixels,
  double dp = _layer,
}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(pixels / dp)
    ..translate((dp - _layer) / 2, (dp - _layer) / 2);
  for (final layer in layers) {
    layer(canvas);
  }
  return recorder.endRecording().toImage(pixels, pixels);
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
  // No die in any picture casts a shadow, in the art or on the captured screens.
  DiePainter.castsShadow = false;

  testWidgets('app icon', (tester) async {
    await tester.runAsync(() async {
      for (final MapEntry(key: density, value: scale) in _densities.entries) {
        for (final (name, layer) in const [
          ('background', _iconBackground),
          ('foreground', _iconForeground),
        ]) {
          await _writePng(
            await _icon([layer], pixels: (_layer * scale).round()),
            '$_resources/mipmap-$density/ic_launcher_$name.png',
          );
        }
      }
      await _writePng(
        await _icon(
          const [_iconBackground, _iconForeground],
          pixels: 512,
          dp: _seen,
        ),
        '$_store/icon-512.png',
      );
    });
  });

  testWidgets('screenshots', (tester) async {
    debugDisableShadows = false;
    // As in a release build.
    WidgetsApp.debugAllowBannerOverride = false;
    for (final (index, shot) in _shots.indexed) {
      useStorage(shot.storage);
      // Taller by the banner strip, which the picture then leaves out.
      await startApp(
        tester,
        screen: Size(_phone.width, _phone.height + bannerHeight),
      );
      await shot.open(tester);
      await tester.runAsync(() async {
        final screen = await _capture(tester, _phone, _phoneRatio);
        await _write(
          await drawPoster(
            screen: screen,
            headline: shot.headline,
            color: SeatColor.values[index % SeatColor.values.length],
            face: 6 - index,
            ratio: _phone.width * _phoneRatio / posterSize.width,
          ),
          'phone/${index + 1}-${shot.name}',
        );
        screen.dispose();
      });
      await tester.pumpWidget(const SizedBox());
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
                const CustomPaint(
                  size: Size.square(236),
                  painter: BoardScene(),
                ),
                const SizedBox(width: space16),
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
