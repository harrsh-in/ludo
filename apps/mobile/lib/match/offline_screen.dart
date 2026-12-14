// Offline match screen: the human plays red against three bots on this device. Top to bottom: turn bar, the two seats drawn at the top, the board, the two seats drawn at the bottom, the action region; all follow the human's seat. Bots roll and move on their own after a thinking pause.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../board/board_view.dart';
import '../l10n/app_localizations.dart';
import '../rules/engine.dart';
import 'action_region.dart';
import 'labels.dart';
import 'clock.dart';
import 'offline_match.dart';
import 'seat_panel.dart';
import 'turn_bar.dart';

class OfflineMatchScreen extends StatefulWidget {
  const OfflineMatchScreen({super.key, this.newMatch});

  /// Starts each match; defaults to the device clock and fair random dice. Tests pass their own clock and dice.
  final OfflineMatch Function()? newMatch;

  @override
  State<OfflineMatchScreen> createState() => _OfflineMatchScreenState();
}

class _OfflineMatchScreenState extends State<OfflineMatchScreen> {
  /// How often the screen looks for bot actions, passed windows and a new countdown second.
  static const tick = Duration(milliseconds: 100);

  late OfflineMatch _match;
  late GameState _state;
  late List<SeatRoll?> _rolls;
  late int _revision;
  var _started = false;
  int? _secondsLeft;
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _start();
    _ticker = Timer.periodic(tick, (_) => _refresh());
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _start() {
    _started = false;
    _match = widget.newMatch?.call() ?? OfflineMatch(DeviceClock());
    _read();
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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TurnBar(state: _state, viewSeat: seat, secondsLeft: _secondsLeft),
            SeatRow(state: _state, rolls: _rolls, viewSeat: seat, top: true),
            Expanded(
              child: Center(
                // TalkBack reads the board as one summary of every seat's pieces. Board taps add no semantics; the piece buttons below are the accessible way to move.
                child: Semantics(
                  key: const ValueKey('board-summary'),
                  container: true,
                  label: boardSummary(AppLocalizations.of(context), _state, seat),
                  child: BoardCard(
                    child: LudoBoard(
                      state: _state,
                      viewSeat: seat,
                      choices: moveChoices(_state, seat),
                      onChoose: (token) => _run(() => _match.move(token)),
                    ),
                  ),
                ),
              ),
            ),
            SeatRow(state: _state, rolls: _rolls, viewSeat: seat, top: false),
            ActionRegion(
              state: _state,
              seat: seat,
              onRoll: () => _run(_match.roll),
              onMove: (token) => _run(() => _match.move(token)),
              onPlayAgain: () => setState(_start),
            ),
          ],
        ),
      ),
    );
  }
}
