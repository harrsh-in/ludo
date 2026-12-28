import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/secure_rng.dart';

void main() {
  Map<int, int> countsOf(int times, int Function() draw) {
    final counts = <int, int>{};
    for (var attempt = 0; attempt < times; attempt++) {
      counts.update(draw(), (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  // Case 12 of docs/LUDO_RULES.md section 10. The limits are over 5 standard deviations wide, so chance alone does not fail them.
  test('every face of the die comes about as often', () {
    final counts = countsOf(6000, SecureGameRng.rollDice);
    expect(counts.keys, unorderedEquals([1, 2, 3, 4, 5, dieSides]));
    expect(counts.values, everyElement(inInclusiveRange(800, 1200)));
  });

  test('a range takes in both ends', () {
    final counts = countsOf(1000, () => SecureGameRng.range(400, 403));
    expect(counts.keys, unorderedEquals([400, 401, 402, 403]));
    expect(SecureGameRng.delay((5, 5)), const Duration(milliseconds: 5));
  });

  test('a pick has no bias for a place in the list', () {
    const items = [0, 1, 2, 3];
    final counts = countsOf(4000, () => SecureGameRng.pickOne(items));
    expect(counts.keys, unorderedEquals(items));
    expect(counts.values, everyElement(inInclusiveRange(850, 1150)));
  });
}
