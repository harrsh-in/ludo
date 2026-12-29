import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/die_throw.dart';
import 'package:ludo/engine/board.dart';
import 'package:vector_math/vector_math_64.dart';

final moments = [for (var step = 0; step <= 1000; step++) step / 1000];
final faces = [for (var value = 1; value <= dieSides; value++) value];

// Every pair of faces, a few times over.
final rolls = [
  for (var attempt = 0; attempt < 3; attempt++)
    for (final from in faces)
      for (final to in faces) (from, to, DieThrow(from, to)),
];

// Which way the cube turned from [before] to [now]: the axis, as long as twice the sine of the angle.
Vector3 spinOf(DieThrow die, double before, double now) {
  final turned = die.at(now).turn.multiplied(die.at(before).turn.transposed());
  return Vector3(
    turned.entry(2, 1) - turned.entry(1, 2),
    turned.entry(0, 2) - turned.entry(2, 0),
    turned.entry(1, 0) - turned.entry(0, 1),
  );
}

void main() {
  test('a resting die lies flat on its value', () {
    for (final value in faces) {
      final die = DieThrow.still(value);
      expect(die.frontAt(1), value);
      expect(die.at(0).lift, 0);
    }
  });

  test(
    'seen corner first, a resting die shows three faces, its value most',
    () {
      for (final value in faces) {
        final turn = cornerView().multiplied(DieThrow.still(value).at(0).turn);
        // How far each face is turned to the viewer: more than 0 is in sight.
        final facing = {
          for (final face in faces)
            face: -turn.multiplied(faceOf(face)).rotated3(Vector3(0, 0, -1)).z,
        };
        expect(facing.values.where((part) => part > 0.1), hasLength(3));
        expect(facing[value], facing.values.reduce(max));
      }
    },
  );

  test('a throw goes from the old face, flat onto the new one', () {
    for (final (from, to, die) in rolls) {
      final start = DieThrow.still(from).at(0).turn;
      expect(die.at(0).turn.absoluteError(start), lessThan(1e-9));
      expect(die.at(1).turn, DieThrow.still(to).at(1).turn);
      expect(die.at(1).lift, 0);
    }
  });

  test('a throw turns on all three axes, and none ever turns back', () {
    for (final (_, _, die) in rolls) {
      final side = spinOf(die, 0, 0.001).y.sign;
      for (final moment in moments.skip(1)) {
        final spin = spinOf(die, moment - 0.001, moment);
        // Up the screen and the same twist always, left or right once for the whole throw.
        final ways = [-spin.x, -spin.z, side * spin.y];
        expect(ways, everyElement(greaterThan(0)));
        expect(die.at(moment).lift, greaterThanOrEqualTo(0));
      }
    }
  });

  test('all six faces are seen, and the number never shows too early', () {
    for (final (_, to, die) in rolls) {
      expect(
        faces.where((value) => moments.any((now) => die.shows(value, now))),
        faces,
      );
      final tops = <int>[];
      for (final moment in moments) {
        final top = die.frontAt(moment);
        if (tops.lastOrNull != top) tops.add(top);
      }
      // It does not come on top, leave and come back just before the end.
      if (tops.length > 2) expect(tops[tops.length - 3], isNot(to));
    }
  });

  test('no frame turns the die so far that it looks to go back', () {
    // A frame at 60 a second, in the shortest roll of 0.7 seconds. Over 45 degrees a cube seems to turn the other way.
    const frame = 1000 / 60 / 700;
    for (final (_, _, die) in rolls) {
      for (var moment = frame; moment < 1; moment += frame) {
        expect(
          spinOf(die, moment - frame, moment).length / 2,
          lessThan(sin(pi / 4)),
        );
      }
    }
  });

  test('each face rests at the angles of the spec', () {
    for (final (value, x, y) in [
      (1, 0.0, 0.0),
      (6, 0.0, pi),
      (2, 0.0, -pi / 2),
      (5, 0.0, pi / 2),
      (3, -pi / 2, 0.0),
      (4, pi / 2, 0.0),
    ]) {
      final expected = Matrix4.rotationX(x)..rotateY(y);
      expect(
        DieThrow.still(value).at(1).turn.absoluteError(expected),
        lessThan(1e-9),
        reason: '$value',
      );
    }
  });

  test('no corner ever goes into the floor of the box', () {
    for (final (_, _, die) in rolls) {
      for (final moment in moments) {
        final (:turn, :lift) = die.at(moment);
        // A die of edge 1 rests with its middle half an edge above the floor.
        final lowest = [
          for (final x in const [-0.5, 0.5])
            for (final y in const [-0.5, 0.5])
              for (final z in const [-0.5, 0.5])
                0.5 + lift + turn.transform3(Vector3(x, y, z)).z,
        ].reduce(min);
        expect(lowest, greaterThanOrEqualTo(-1e-9));
      }
    }
  });

  test('no two throws take the same way', () {
    final ways = {
      for (var attempt = 0; attempt < 20; attempt++)
        DieThrow(3, 3).at(0.4).turn.storage.join(),
    };
    expect(ways.length, greaterThan(1));
  });
}
