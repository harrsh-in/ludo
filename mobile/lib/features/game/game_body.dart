import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/board_frame.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/game_board.dart';
import 'package:ludo/features/game/player_panel.dart';
import 'package:ludo/features/game/status_pill.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:material_ui/material_ui.dart';

// The colors beside each edge of the board, from left to right, next to their yards.
const _above = [SeatColor.red, SeatColor.green];
const _below = [SeatColor.blue, SeatColor.yellow];

// Everything under the top bar, all of it in sight at once, with the framed board as wide as the phone (docs/LUDO_UI_SPEC.md, screen 3 and section 7).
class GameBody extends StatelessWidget {
  const GameBody(this.turn, {super.key});

  final Turn turn;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // A narrow phone, or one too short for a full width board with the full size corners.
      final isCompact =
          constraints.maxWidth <= compactScreenWidth ||
          constraints.maxHeight <
              constraints.maxWidth + 2 * (dieBoxSize + space4) + space12;
      final rows = [
        for (final colors in const [_above, _below])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: space8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final color in colors)
                  PlayerPanel(turn, color, isCompact: isCompact),
              ],
            ),
          ),
      ];
      return Column(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: space4,
              children: [
                rows.first,
                Flexible(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        BoardFrame(child: GameBoard(turn)),
                        const Center(child: StatusPill()),
                      ],
                    ),
                  ),
                ),
                rows.last,
              ],
            ),
          ),
          // Clear of the banner, against taps meant for the die.
          const SizedBox(height: space12),
        ],
      );
    },
  );
}
