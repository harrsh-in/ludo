import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/ludo_match.dart';

import 'engine_cases.dart';

void main() {
  final file = jsonDecode(
    File(engineCasesPath).readAsStringSync(),
  ) as Map<String, dynamic>;

  test('the server has the step times of the app', () {
    expect(file['stepTimes'], stepTimes);
  });

  for (final engineCase
      in (file['cases'] as List<dynamic>).cast<Map<String, dynamic>>()) {
    test(engineCase['name'] as String, () {
      var match = LudoMatch.fromJson(engineCase['match']);
      for (final step
          in (engineCase['steps'] as List<dynamic>)
              .cast<Map<String, dynamic>>()) {
        final (played, after) = playStep(
          match,
          step['die'] as int,
          step['token'] as int? ?? 0,
        );
        // The long games save the match only now and then.
        if (!step.containsKey('after')) played.remove('after');
        expect(jsonDecode(jsonEncode(played)), step);
        match = after;
      }
    });
  }
}
