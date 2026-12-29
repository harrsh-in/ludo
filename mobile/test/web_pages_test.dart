import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/web_address.dart';
import 'package:ludo/features/settings/privacy_setting.dart';
import 'package:material_ui/material_ui.dart';

// The pages of web/public, and what they share with the app and nginx.
const _site = 'https://$webHost';
const _public = '../web/public/';

String _read(String path) => File('../$path').readAsStringSync();

String? _first(String pattern, String text) =>
    RegExp(pattern).firstMatch(text)?[1];

String? _canonical(String page) =>
    _first('rel="canonical" href="([^"]+)"', page);

String? _description(String page) =>
    _first('name="description" content="([^"]+)"', page);

String? _title(String page) => _first('<title>([^<]+)</title>', page);

// The file that nginx serves for [address], as its `try_files` rule does.
String _fileFor(String address) => switch (Uri.parse(address).path) {
  '' || '/' => 'index.html',
  final path when path.contains('.') => path.substring(1),
  final path => '${path.substring(1)}.html',
};

void main() {
  final files = {
    for (final file in Directory(
      _public,
    ).listSync(recursive: true).whereType<File>())
      file.path.substring(_public.length): file,
  };
  final pages = {
    for (final MapEntry(key: name, value: file) in files.entries)
      if (name.endsWith('.html')) name: file.readAsStringSync(),
  };
  final style = _read('web/public/style.css');

  test('the pages have no script, form or inline style', () {
    for (final MapEntry(key: name, value: page) in pages.entries) {
      // The data for search engines is not a script that runs.
      expect(
        page,
        isNot(
          matches(
            RegExp(
              r'<(form|style|iframe)|<script(?! type="application/ld\+json")|\s(style|on\w+)=',
            ),
          ),
        ),
        reason: name,
      );
    }
  });

  test('nothing is loaded from another site', () {
    for (final MapEntry(key: name, value: page) in pages.entries) {
      for (final match in RegExp(
        r'(?:src=|<link rel="(?:stylesheet|icon|apple-touch-icon)" href=)"([^"]+)"',
      ).allMatches(page)) {
        expect(match[1], startsWith('/'), reason: name);
      }
    }
    expect(style, isNot(matches(RegExp(r'url\(|@import'))));
  });

  test('every link to our own pages and pictures leads to one', () {
    final links = [
      for (final page in pages.values)
        for (final match in RegExp(
          '(?:href|src|content)="((?:$_site)?/[^"]*)"',
        ).allMatches(page))
          match[1]!,
    ];
    expect(links, isNotEmpty);
    for (final link in links) {
      expect(files, contains(_fileFor(link)), reason: link);
    }
  });

  test('the pages the app and its links open exist', () {
    expect(files, contains(_fileFor('$privacyPolicyPage')));

    final joinLocation = _first(
      'location ~ "([^"]+)"',
      _read('api/nginx/ludo.conf'),
    );
    expect(RegExp(joinLocation!).hasMatch('/join/012345'), isTrue);
    expect(pages['join.html'], contains('echo var="ludo_code"'));

    final appId = _first(
      'applicationId = "([^"]+)"',
      File('android/app/build.gradle.kts').readAsStringSync(),
    );
    for (final name in ['index.html', 'join.html']) {
      expect(
        pages[name],
        contains('https://play.google.com/store/apps/details?id=$appId"'),
        reason: name,
      );
    }
  });

  test('the pages use the colors, the name and the words of the app', () {
    String hex(Color color) =>
        '#${color.toARGB32().toRadixString(16).substring(2)}';
    const light = AppColors.light;
    const dark = AppColors.dark;
    for (final declaration in [
      'background: light-dark(${hex(light.background)}, ${hex(dark.background)});',
      'color: light-dark(${hex(light.text)}, ${hex(dark.text)});',
      'background: ${hex(light.highlight)};',
      'border: 2px solid ${hex(dieShade)};',
      'background: ${hex(dieFace)};',
      'color: ${hex(dicePip)};',
    ]) {
      expect(style, contains(declaration));
    }

    for (final MapEntry(key: name, value: page) in pages.entries) {
      expect(_title(page), contains(appName), reason: name);
    }

    final app = [
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>())
        file.readAsStringSync(),
    ].join();
    for (final (name, label) in const [
      ('index.html', 'Play Online'),
      ('index.html', 'Create Game'),
      ('index.html', 'Start Game'),
      ('delete-profile.html', 'Delete online profile'),
    ]) {
      expect(app, contains("'$label'"));
      expect(pages[name], contains(label), reason: name);
    }
  });

  test('each listed page has its own text and address, in the sitemap', () {
    final listed = {
      for (final MapEntry(key: name, value: page) in pages.entries)
        if (!page.contains('content="noindex"')) name: page,
    };
    for (final read in [_title, _description]) {
      final texts = listed.values.map(read).toSet();
      expect(texts, everyElement(isNotNull));
      expect(texts, hasLength(listed.length));
    }
    for (final MapEntry(key: name, value: page) in listed.entries) {
      expect(_fileFor(_canonical(page)!), name);
    }
    expect(
      RegExp('<loc>([^<]+)</loc>')
          .allMatches(_read('web/public/sitemap.xml'))
          .map((match) => match[1]),
      unorderedEquals(listed.values.map(_canonical)),
    );
    expect(
      _read('web/public/robots.txt'),
      contains('Sitemap: $_site/sitemap.xml'),
    );
  });

  test('a shared link shows its text and a small picture', () {
    for (final name in ['index.html', 'join.html']) {
      final page = pages[name]!;
      expect(
        _first('property="og:description" content="([^"]+)"', page),
        _description(page),
        reason: name,
      );
      final picture = _first('property="og:image" content="([^"]+)"', page);
      // WhatsApp leaves out a picture that is much bigger.
      expect(files[_fileFor(picture!)]?.lengthSync(), lessThan(300000));
    }
    final home = pages['index.html']!;
    expect(
      _first('property="og:url" content="([^"]+)"', home),
      _canonical(home),
    );
    // The game is never shown as offline only (user choice).
    for (final text in [_title(home), _description(home)]) {
      expect(text?.toLowerCase(), contains('online'));
    }
  });

  test('the privacy page says what is deleted when, and the age', () {
    expect(
      pages['privacy.html'],
      allOf(
        contains('nobody has been in it for 24 hours'),
        contains('after 12 months with no use'),
        contains('backups of the server for 30 days'),
        contains('aged 13 and over'),
      ),
    );
  });
}
