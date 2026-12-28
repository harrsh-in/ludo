import 'dart:math';

import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/secure_rng.dart';
import 'package:material_ui/material_ui.dart';

// How the cube rests to show each face, as turns about X and Y (docs/LUDO_UI_SPEC.md section 5).
(double, double) _restingOf(int value) => switch (value) {
  1 => (0, 0),
  2 => (0, -pi / 2),
  3 => (-pi / 2, 0),
  4 => (pi / 2, 0),
  5 => (0, pi / 2),
  _ => (0, pi),
};

// Where the face with [value] pips sits on the cube: the way back from how it rests.
Matrix4 faceOf(int value) {
  final (x, y) = _restingOf(value);
  return Matrix4.rotationY(-y)..rotateX(-x);
}

// The tumble of the die from one face to another: whole turns about each axis on the way.
class DieSpin {
  const DieSpin._(this._start, this._change);

  factory DieSpin.still(int value) {
    final (x, y) = _restingOf(value);
    return DieSpin._((x, y), (0, 0, 0));
  }

  // Some paths show [to], leave it and come back just before they stop. Those are drawn again.
  factory DieSpin.roll(int from, int to) {
    final (fromX, fromY) = _restingOf(from);
    final (toX, toY) = _restingOf(to);
    double turns(int min, int max) =>
        SecureGameRng.range(min, max) *
        SecureGameRng.pickOne(const [-2, 2]) *
        pi;
    while (true) {
      final spin = DieSpin._(
        (fromX, fromY),
        (toX - fromX + turns(2, 4), toY - fromY + turns(2, 4), turns(1, 2)),
      );
      if (spin._endsClean(to)) return spin;
    }
  }

  static const _samples = 400;

  final (double, double) _start;
  final (double, double, double) _change;

  // The cube at [progress], from 0 to 1.
  Matrix4 at(double progress) {
    final (x, y) = _start;
    final (changeX, changeY, changeZ) = _change;
    return Matrix4.rotationX(x + changeX * progress)
      ..rotateY(y + changeY * progress)
      ..rotateZ(changeZ * progress);
  }

  // How far the middle of a face is behind the middle of the cube: from -1, at the front, to 1.
  double depthOf(int value, double progress) =>
      (at(progress)
            ..multiply(faceOf(value))
            ..translateByDouble(0, 0, -1, 1))
          .getTranslation()
          .z;

  int frontAt(double progress) =>
      Iterable.generate(dieSides, (index) => index + 1).reduce(
        (first, second) => depthOf(first, progress) <= depthOf(second, progress)
            ? first
            : second,
      );

  bool _endsClean(int to) {
    // The last three faces to come to the front, the latest first.
    final faces = <int>[];
    for (var step = _samples; step >= 0 && faces.length < 3; step--) {
      final face = frontAt(step / _samples);
      if (faces.lastOrNull != face) faces.add(face);
    }
    return faces.length < 3 || faces.last != to;
  }
}
