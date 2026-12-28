import 'dart:math';

import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/secure_rng.dart';
import 'package:vector_math/vector_math_64.dart';

// The die at one moment of a throw: how the cube is turned, and how high it is off the floor of its box, in die edges.
typedef DiePose = ({Matrix4 turn, double lift});

// How the cube rests to show each face, as turns about X and Y (docs/LUDO_UI_SPEC.md section 5).
(double, double) _restingOf(int value) => switch (value) {
  1 => (0, 0),
  2 => (0, -pi / 2),
  3 => (-pi / 2, 0),
  4 => (pi / 2, 0),
  5 => (0, pi / 2),
  _ => (0, pi),
};

Matrix4 _resting(int value) {
  final (x, y) = _restingOf(value);
  return Matrix4.rotationX(x)..rotateY(y);
}

// Where the face with [value] pips sits on the cube: the way back from how it rests.
Matrix4 faceOf(int value) {
  final (x, y) = _restingOf(value);
  return Matrix4.rotationY(-y)..rotateX(-x);
}

// A view from above and corner first, so both sides of the die get the same room for their pips.
Matrix4 cornerView() => Matrix4.rotationX(-0.8)..rotateZ(pi / 4);

final List<int> _values = List.unmodifiable(
  Iterable.generate(dieSides, (index) => index + 1),
);
// The way each face looks on the cube, by value.
final _normals = {
  for (final value in _values) value: faceOf(value).rotated3(Vector3(0, 0, -1)),
};

// [base] turned on by [angle] about [axis].
Matrix4 _turned(Vector3 axis, double angle, Matrix4 base) =>
    (Matrix4.identity()..rotate(axis, angle))..multiply(base);

double _random(int min, int max) => SecureGameRng.range(min, max) / 100;

// Two whole turns.
const _spin = 4 * pi;
// When the toss and then the bounce end, and how high each goes.
const _hops = [(end: 0.5, height: 0.8), (end: 0.75, height: 0.25)];

// A throw of the die, worked out in full before it starts: a steady spin about one tilted axis, so it turns on all three axes and none ever turns back. The way from the old face to the new one is blended in along the way, too gently to turn any of them round.
class DieThrow {
  const DieThrow._(
    this._start,
    this._end,
    this._axis,
    this._spinAngle,
    this._blendAxis,
    this._blendAngle,
  );

  // A die that only rests on [value].
  factory DieThrow.still(int value) {
    final turn = _resting(value);
    return DieThrow._(turn, turn, Vector3(1, 0, 0), 0, Vector3(1, 0, 0), 0);
  }

  // A throw from the face [from] to the face [to], which is decided already. It always rolls forward and twists the same way. Whether it leans left or right, and how far, is drawn again until all six faces are seen on the way.
  factory DieThrow(int from, int to) {
    final start = _resting(from);
    final end = _resting(to);
    final between = Quaternion.fromRotation(
      end.multiplied(start.transposed()).getRotation(),
    );
    // The same face needs no way between, and has no axis for it.
    final isSame = between.axis.length2 == 0;
    final blendAxis = isSame ? Vector3(1, 0, 0) : between.axis;
    // Always the short way round, which is half a turn at most.
    var blendAngle = isSame ? 0.0 : between.radians;
    if (blendAngle > pi) blendAngle -= 2 * pi;
    while (true) {
      // Each part is big enough that the blend can never turn it round.
      final axis = Vector3(
        -_random(70, 100),
        SecureGameRng.pickOne(const [-1, 1]) * _random(50, 80),
        -_random(40, 60),
      )..normalize();
      final die = DieThrow._(start, end, axis, _spin, blendAxis, blendAngle);
      if (die._isFair(to)) return die;
    }
  }

  static const _samples = 1000;

  final Matrix4 _start;
  final Matrix4 _end;
  final Vector3 _axis;
  final double _spinAngle;
  final Vector3 _blendAxis;
  final double _blendAngle;

  // The die at [progress], from 0 to 1.
  DiePose at(double progress) {
    if (progress >= 1 || _spinAngle == 0) {
      return (turn: _end.clone(), lift: 0);
    }
    // It slows only a little and lands still moving, as a real die slaps down. Easing to a stop looks like it hangs.
    final done = progress * (1.3 - 0.3 * progress);
    final turn = _turned(
      _axis,
      _spinAngle * done,
      _turned(_blendAxis, _blendAngle * done, _start),
    );
    // How much higher the middle must be for the lowest corner to stay on the floor.
    final depth = turn.getRow(2);
    final reach = (depth.x.abs() + depth.y.abs() + depth.z.abs() - 1) / 2;
    return (turn: turn, lift: _hop(progress) + reach);
  }

  double _hop(double progress) {
    var start = 0.0;
    for (final (:end, :height) in _hops) {
      if (progress < end) {
        final part = (progress - start) / (end - start);
        return 4 * height * part * (1 - part);
      }
      start = end;
    }
    return 0;
  }

  // The face that is most on top at [progress].
  int frontAt(double progress) => _front(_depthAt(progress));

  // Whether the face with [value] pips is clearly in sight at [progress].
  bool shows(int value, double progress) => _shows(value, _depthAt(progress));

  // How the die at [progress] turns its faces to the viewer.
  Vector3 _depthAt(double progress) => at(progress).turn.getRow(2).xyz;

  static int _front(Vector3 depth) => _values.reduce(
    (first, second) =>
        depth.dot(_normals[first] ?? depth) <=
            depth.dot(_normals[second] ?? depth)
        ? first
        : second,
  );

  static bool _shows(int value, Vector3 depth) =>
      depth.dot(_normals[value] ?? Vector3.zero()) < -0.3;

  // All six faces are seen, and [to] does not come on top just before the end, leave and come back.
  bool _isFair(int to) {
    final unseen = _values.toSet();
    final faces = <int>[];
    for (var step = _samples; step >= 0; step--) {
      final depth = _depthAt(step / _samples);
      unseen.removeWhere((value) => _shows(value, depth));
      final face = _front(depth);
      if (faces.lastOrNull != face) faces.add(face);
    }
    return unseen.isEmpty && (faces.length < 3 || faces[2] != to);
  }
}
