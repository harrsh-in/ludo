import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/features/game/die_spin.dart';

// The faces that come to the front, in order.
List<int> seenBy(DieSpin spin) {
  final faces = <int>[];
  for (var step = 0; step <= 1000; step++) {
    final face = spin.frontAt(step / 1000);
    if (faces.isEmpty || faces.last != face) faces.add(face);
  }
  return faces;
}

void main() {
  final faces = [for (var value = 1; value <= dieSides; value++) value];

  test('a resting die shows its value, with 7 around the back of it', () {
    for (final value in faces) {
      final spin = DieSpin.still(value);
      expect(spin.frontAt(1), value);
      expect(spin.depthOf(7 - value, 1), closeTo(1, 0.001));
    }
  });

  test('a roll tumbles from the old face and stops on the new one', () {
    for (final from in faces) {
      for (final to in faces) {
        for (var attempt = 0; attempt < 3; attempt++) {
          final seen = seenBy(DieSpin.roll(from, to));
          expect(seen.first, from);
          expect(seen.last, to);
          // The winning face never shows just before, leaves and comes back.
          expect(seen[seen.length - 3], isNot(to), reason: '$from to $to');
        }
      }
    }
  });

  test('no two rolls take the same path', () {
    final paths = {
      for (var attempt = 0; attempt < 20; attempt++)
        seenBy(DieSpin.roll(3, 3)).join(),
    };
    expect(paths.length, greaterThan(1));
  });
}
