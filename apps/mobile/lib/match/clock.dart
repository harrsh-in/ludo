// Elapsed-time clock for offline matches (docs/product/turns.md, timing contract). Time only moves forward and keeps running while the app is in the background or the phone sleeps.

/// Time since the match clock started.
abstract interface class MatchClock {
  Duration get now;
}

/// Device clock for offline play.
///
/// A monotonic stopwatch can stop while the phone is asleep, and the wall clock can be changed by the user. Each reading advances by the larger of the two, so sleep still counts and a wall clock set backwards never rewinds the match.
class DeviceClock implements MatchClock {
  DeviceClock({Duration Function()? monotonic, DateTime Function()? wall})
    : _monotonic = monotonic ?? (Stopwatch()..start()).elapsedFunction,
      _wall = wall ?? DateTime.now {
    _lastMonotonic = _monotonic();
    _lastWall = _wall();
  }

  final Duration Function() _monotonic;
  final DateTime Function() _wall;
  late Duration _lastMonotonic;
  late DateTime _lastWall;
  Duration _elapsed = Duration.zero;

  @override
  Duration get now {
    final monotonic = _monotonic();
    final wall = _wall();
    final byMonotonic = monotonic - _lastMonotonic;
    final byWall = wall.difference(_lastWall);
    _elapsed += byWall > byMonotonic ? byWall : byMonotonic;
    _lastMonotonic = monotonic;
    _lastWall = wall;
    return _elapsed;
  }
}

extension on Stopwatch {
  Duration Function() get elapsedFunction =>
      () => elapsed;
}
