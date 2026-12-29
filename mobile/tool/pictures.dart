// What the tools that draw pictures of the app share: its fonts, a capture of the test screen, and a PNG file.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/text_styles.dart';

// Tests draw no real text or icons until the fonts are loaded.
Future<void> loadFonts() async {
  for (final (family, asset) in const [
    (appFont, 'assets/fonts/Baloo2.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

// What is on the test screen, [size] of it from the top left.
Future<ui.Image> capture(WidgetTester tester, Size size, [double ratio = 1]) {
  final layer = tester.binding.renderViews.first.debugLayer;
  return (layer as OffsetLayer).toImage(Offset.zero & size, pixelRatio: ratio);
}

Future<File> writePng(ui.Image image, String path) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes?.buffer.asUint8List() ?? const []);
}
