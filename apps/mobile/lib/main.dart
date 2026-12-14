import 'package:material_ui/material_ui.dart';

import 'board/board_view.dart';
import 'board/homes.dart';
import 'rules/engine.dart';

void main() {
  runApp(const LudoApp());
}

/// Every token in its yard, red to roll. Shown until the offline match (M3-04) replaces this screen.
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
    return MaterialApp(
      title: 'Ludo',
      home: Scaffold(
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
              Expanded(
                child: Center(child: LudoBoard(state: startingPosition())),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
