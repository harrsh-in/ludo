import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'board/board_view.dart';
import 'board/homes.dart';
import 'match/action_region.dart';
import 'match/clock.dart';
import 'match/timed_match.dart';
import 'rules/engine.dart';

void main() {
  runApp(const LudoApp());
}

/// Every token in its yard, red to roll.
GameState startingPosition() => GameState(
  turn: 0,
  phase: Phase.roll,
  die: 0,
  sixes: 0,
  seats: [
    for (var seat = 0; seat < Board.seats; seat++)
      Seat(
        kind: seat == 0 ? SeatKind.human : SeatKind.bot,
        status: SeatStatus.playing,
        missed: 0,
        tokens: List.filled(Board.tokensPerSeat, Board.yard),
      ),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

class LudoApp extends StatelessWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Ludo', home: BoardPreview());
  }
}

/// Temporary preview of the board and action region: whoever's turn it is can roll and move, so every seat is played from this device. Turn windows run on the device clock; no bots yet. The offline match (M3-04) replaces it.
class BoardPreview extends StatefulWidget {
  const BoardPreview({super.key});

  @override
  State<BoardPreview> createState() => _BoardPreviewState();
}

class _BoardPreviewState extends State<BoardPreview> {
  final _random = Random();
  final _match = TimedMatch(startingPosition(), DeviceClock());
  late GameState _state = _match.state;
  int? _secondsLeft;
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _secondsLeft = _match.secondsLeft;
    // Redraw the countdown and apply passed deadlines a few times a second.
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _refresh());
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _refresh() => setState(() {
    _secondsLeft = _match.secondsLeft;
    _state = _match.state;
  });

  void _run(ApplyResult Function() action) {
    if (action() is Accepted) _refresh();
  }

  String get _status {
    if (_state.phase == Phase.ended) return 'Game over';
    final name = homeStyles[_state.turn].name;
    final phase = _state.phase == Phase.roll ? '$name to roll' : '$name rolled ${_state.die} • Choose a piece';
    return '$phase • ${_secondsLeft}s';
  }

  @override
  Widget build(BuildContext context) {
    final seat = _state.turn;
    return Scaffold(
      backgroundColor: BoardColours.canvas,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(
              height: 48,
              child: Center(
                child: Text('Ludo', style: TextStyle(fontSize: 24, color: BoardColours.ink)),
              ),
            ),
            Text(_status, style: const TextStyle(fontSize: 18, color: BoardColours.ink)),
            Expanded(
              child: Center(
                child: LudoBoard(
                  state: _state,
                  choices: moveChoices(_state, seat),
                  onChoose: (token) => _run(() => _match.move(seat, token)),
                ),
              ),
            ),
            ActionRegion(
              state: _state,
              seat: seat,
              onRoll: () => _run(() => _match.roll(seat, _random.nextInt(6) + 1)),
              onMove: (token) => _run(() => _match.move(seat, token)),
            ),
          ],
        ),
      ),
    );
  }
}
