// Offline match screen: one human plays red against three bots, or 2–4 humans share the phone with bots in the empty seats. Top to bottom: turn bar, the two seats drawn at the top, the board, the two seats drawn at the bottom, the action region. The board is drawn from the first human's seat and never turns; the action region and board taps act for the human seat to move. Bots roll and move on their own after a thinking pause. Once the game is over the finished board stays a moment, then the results take its place.

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board/board_view.dart';
import '../l10n/app_localizations.dart';
import '../rules/engine.dart';
import 'action_region.dart';
import 'labels.dart';
import 'offline_match.dart';
import 'seat_panel.dart';
import 'turn_bar.dart';

class OfflineMatchScreen extends StatefulWidget {
  const OfflineMatchScreen({super.key, required this.match, this.onEnded});

  /// The match shown. It belongs to the caller, so leaving the screen keeps it for Resume.
  final OfflineMatch match;

  /// Called once, [resultsPause] after the screen first sees the game over, with the final state.
  final ValueChanged<GameState>? onEnded;

  /// How long the finished board stays before the results: long enough to see the last piece land.
  static const resultsPause = Duration(milliseconds: 1500);

  @override
  State<OfflineMatchScreen> createState() => _OfflineMatchScreenState();
}

class _OfflineMatchScreenState extends State<OfflineMatchScreen> {
  /// How often the screen looks for bot actions, passed windows and a new countdown second.
  static const tick = Duration(milliseconds: 100);

  OfflineMatch get _match => widget.match;
  late GameState _state;
  late List<SeatRoll?> _rolls;
  late int _revision;
  var _started = false;
  int? _secondsLeft;
  late final Timer _ticker;
  Timer? _results;

  @override
  void initState() {
    super.initState();
    _read();
    _ticker = Timer.periodic(tick, (_) => _refresh());
  }

  @override
  void dispose() {
    _ticker.cancel();
    _results?.cancel();
    super.dispose();
  }

  void _read() {
    final revision = _match.revision;
    // A fresh state only when the game changed, so a countdown second never restarts the board's hop.
    if (!_started || revision != _revision) {
      _state = _match.state;
      _rolls = _match.rolls;
    }
    _started = true;
    _revision = revision;
    _secondsLeft = _match.secondsLeft;
    final onEnded = widget.onEnded;
    if (_state.phase == Phase.ended && _results == null && onEnded != null) {
      final ended = _state;
      // Only while this screen is showing: once Back has taken the player home, Resume opens the game and its results wait for it.
      _results = Timer(OfflineMatchScreen.resultsPause, () {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) onEnded(ended);
      });
    }
  }

  /// Redraws only when the game or the shown second changed.
  void _refresh() {
    if (_match.revision != _revision || _match.secondsLeft != _secondsLeft) setState(_read);
  }

  void _run(ApplyResult Function() action) {
    if (action() is Accepted) setState(_read);
  }

  @override
  Widget build(BuildContext context) {
    final seat = _match.humanSeat;
    final acting = _match.humanSeats.contains(_state.turn) ? _state.turn : seat;
    final shared = _match.shared;
    // Tapping the seat's own die rolls too, as on a real board; Roll stays the accessible path.
    final canRoll = legalActions(_state).any((action) => action is RollAction && action.seat == acting);
    final rollSeat = canRoll ? acting : null;
    void roll() => _run(_match.roll);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TurnBar(state: _state, viewSeat: seat, secondsLeft: _secondsLeft, shared: shared),
            // The seat panels hug the board's corners; on a short screen the board shrinks first.
            Expanded(
              child: LayoutBuilder(
                builder: (context, space) {
                  final side = math.max(0.0, math.min(space.maxWidth, space.maxHeight - 2 * SeatRow.height));
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SeatRow(state: _state, rolls: _rolls, viewSeat: seat, top: true, shared: shared, rollSeat: rollSeat, onRoll: roll),
                      SizedBox.square(
                        dimension: side,
                        // TalkBack reads the board as one summary of every seat's pieces. Board taps add no semantics; the piece buttons below are the accessible way to move.
                        child: Semantics(
                          key: const ValueKey('board-summary'),
                          container: true,
                          label: boardSummary(AppLocalizations.of(context), _state, seat, shared: shared),
                          child: BoardCard(
                            child: LudoBoard(
                              state: _state,
                              viewSeat: seat,
                              choices: moveChoices(_state, acting),
                              onChoose: (token) => _run(() => _match.move(token)),
                            ),
                          ),
                        ),
                      ),
                      SeatRow(state: _state, rolls: _rolls, viewSeat: seat, top: false, shared: shared, rollSeat: rollSeat, onRoll: roll),
                    ],
                  );
                },
              ),
            ),
            ActionRegion(state: _state, seat: acting, onRoll: roll, onMove: (token) => _run(() => _match.move(token))),
          ],
        ),
      ),
    );
  }
}
