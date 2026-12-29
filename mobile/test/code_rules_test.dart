// What docs/LUDO_RULES.md asks of the code itself, read from the files of lib/.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final sources = {
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart'))
        file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
  };

  test('all chance comes from one secure generator (section 3)', () {
    final made = [
      for (final MapEntry(key: path, value: code) in sources.entries)
        for (final _ in RegExp(r'\bRandom(\.secure)?\(').allMatches(code)) path,
    ];
    expect(made, ['lib/engine/secure_rng.dart']);
    expect(sources[made.single], contains('Random.secure()'));
  });

  test('the engine has no Flutter or UI in it (section 1)', () {
    final imports = [
      for (final MapEntry(key: path, value: code) in sources.entries)
        if (path.startsWith('lib/engine/'))
          for (final line in code.split('\n'))
            if (line.startsWith('import ')) line,
    ];
    expect(imports, isNotEmpty);
    expect(
      imports,
      everyElement(
        anyOf(
          startsWith("import 'dart:math'"),
          startsWith("import 'package:ludo/engine/"),
        ),
      ),
    );
  });
}
