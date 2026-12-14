import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'board/board_view.dart';
import 'board/homes.dart';
import 'match/action_region.dart';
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

/// Temporary preview of the board and action region: whoever's turn it is can roll and move, so every seat is played from this device. No bots or timers yet. The offline match (M3-04) replaces it.
class BoardPreview extends StatefulWidget {
  const BoardPreview({super.key});

  @override
  State<BoardPreview> createState() => _BoardPreviewState();
}

class _BoardPreviewState extends State<BoardPreview> {
  final _random = Random();
  GameState _state = startingPosition();

  void _run(Command command) {
    final result = apply(_state, command);
    if (result is Accepted) setState(() => _state = result.state);
  }

  String get _status {
    if (_state.phase == Phase.ended) return 'Game over';
    final name = homeStyles[_state.turn].name;
    return _state.phase == Phase.roll ? '$name to roll' : '$name rolled ${_state.die} • Choose a piece';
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
                child: LudoBoard(state: _state, choices: moveChoices(_state, seat), onChoose: (token) => _run(MoveCommand(seat, token))),
              ),
            ),
            ActionRegion(
              state: _state,
              seat: seat,
              onRoll: () => _run(RollCommand(seat, _random.nextInt(6) + 1)),
              onMove: (token) => _run(MoveCommand(seat, token)),
            ),
          ],
        ),
      ),
    );
  }
}
