import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/server_message.dart';

// The steps of an online game as they are shown: each has its time on screen before the next one, however late or close together they come.
class TurnQueue {
  TurnQueue(this._show);

  final ValueChanged<TurnMessage> _show;
  // The steps not shown yet, each with the time since it came.
  final _waiting = <(TurnMessage, Stopwatch)>[];
  // The version of the step on screen, and when its time is up.
  int? _version;
  late DateTime _ends;
  // Runs while that step has its time.
  Timer? _timer;

  void add(TurnMessage turn) {
    // The step on screen told again, as when someone comes or goes.
    if (turn.version == _version) return _show(turn);
    final index = _waiting.indexWhere(
      (waiting) => waiting.$1.version == turn.version,
    );
    final since = clock.stopwatch()..start();
    if (index >= 0) {
      // Told again it has less time left, but it is shown in full.
      _waiting[index] = (turn.copyWith(wait: _waiting[index].$1.wait), since);
      return;
    }
    _waiting.add((turn, since));
    if (_lag > maxStepLag) {
      _waiting.removeRange(0, _waiting.length - 1);
      _timer?.cancel();
      _timer = null;
    }
    if (_timer == null) _next();
  }

  // What is shown next is not what follows the step on screen, as after a lost line.
  void clear() {
    _timer?.cancel();
    _timer = null;
    _version = null;
    _waiting.clear();
  }

  // How long the newest step would wait to be shown.
  Duration get _lag => _waiting
      .take(_waiting.length - 1)
      .fold(
        _timer == null ? Duration.zero : _ends.difference(clock.now()),
        (sum, waiting) => sum + (waiting.$1.wait ?? Duration.zero),
      );

  void _next() {
    _timer = null;
    if (_waiting.isEmpty) return;
    final (turn, since) = _waiting.removeAt(0);
    _version = turn.version;
    // The time for a tap has run since the step came.
    _show(switch (turn.timeLeft) {
      final left? => turn.copyWith(timeLeft: left - since.elapsed),
      null => turn,
    });
    if (turn.wait case final wait?) {
      _ends = clock.now().add(wait);
      _timer = Timer(wait, _next);
    } else {
      _next();
    }
  }
}
