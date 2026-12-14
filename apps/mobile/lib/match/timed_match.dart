// Turn windows for an offline match on top of the pure rules engine (docs/product/turns.md). Every phase that opens gets a deadline: 20 s to roll, 40 s to move from the accepted roll. An action counts only strictly before its deadline. A passed deadline applies one `expire`, and the next phase opens at that deadline, so the match never pauses, even when nobody is looking.

import '../rules/engine.dart';
import 'clock.dart';

const Duration rollWindow = Duration(seconds: 20);
const Duration moveWindow = Duration(seconds: 40);

class TimedMatch {
  TimedMatch(GameState initial, this.clock) : _state = initial.copy() {
    _open(clock.now);
  }

  final MatchClock clock;
  GameState _state;
  Duration? _deadline;

  /// Current state, after applying every deadline that has passed.
  GameState get state {
    expireDue();
    return _state.copy();
  }

  /// Clock time the current phase ends, or null once the game has ended.
  Duration? get deadline {
    expireDue();
    return _deadline;
  }

  /// Whole seconds left in the current phase, rounded up, or null once the game has ended.
  int? get secondsLeft {
    final now = clock.now;
    _expireUntil(now);
    final deadline = _deadline;
    if (deadline == null) return null;
    final left = deadline - now;
    return (left.inMicroseconds / Duration.microsecondsPerSecond).ceil();
  }

  ApplyResult roll(int seat, int die) => _act(RollCommand(seat, die));

  ApplyResult move(int seat, int token) => _act(MoveCommand(seat, token));

  /// Applies an `expire` for every deadline that has passed, oldest first. Returns how many were applied.
  int expireDue() => _expireUntil(clock.now);

  ApplyResult _act(Command command) {
    final now = clock.now;
    _expireUntil(now);
    final result = apply(_state, command);
    if (result is Accepted) {
      _state = result.state;
      _open(now);
    }
    return result;
  }

  int _expireUntil(Duration now) {
    var applied = 0;
    while (_deadline != null && now >= _deadline!) {
      final at = _deadline!;
      final result = apply(_state, ExpireCommand(_state.turn));
      if (result is! Accepted) throw StateError('expire rejected: ${(result as Rejected).reason.code}');
      _state = result.state;
      _open(at);
      applied++;
    }
    return applied;
  }

  void _open(Duration at) {
    _deadline = switch (_state.phase) {
      Phase.roll => at + rollWindow,
      Phase.move => at + moveWindow,
      Phase.ended => null,
    };
  }
}
