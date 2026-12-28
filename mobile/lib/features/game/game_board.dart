import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/board_places.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/board_painter.dart';
import 'package:ludo/features/game/board_token.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/pulse_rings.dart';
import 'package:ludo/features/game/token_spots.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/game/turn_text.dart';
import 'package:ludo/features/game/yard_marks.dart';
import 'package:material_ui/material_ui.dart';

// The board with its 16 tokens. A person picks a token by a tap on or near its square.
class GameBoard extends ConsumerWidget {
  const GameBoard(this.turn, {super.key});

  final Turn turn;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final Turn(:match, :phase, :token, :wait) = turn;
    final active = match.activeSeat;
    final isChoosing = phase == TurnPhase.waitingForToken && !turn.isLost;
    final canChoose = isChoosing && turn.isMine;
    final spots = tokenSpots(match);
    final legal = {
      if (isChoosing)
        for (final token in match.legalMoves.keys) (active.color, token),
    };
    final mover = phase == TurnPhase.moving ? (active.color, token) : null;
    final walk = walkOf(turn);
    int layerOf(TokenId id) => id == mover
        ? 2
        : legal.contains(id)
        ? 1
        : 0;
    // The later a token is drawn, the higher it lies. Among equals a lower pin covers the one above.
    final inOrder = spots.entries.toList()
      ..sort((first, second) {
        final byLayer = layerOf(first.key) - layerOf(second.key);
        return byLayer != 0
            ? byLayer
            : first.value.center.dy.compareTo(second.value.center.dy);
      });
    void choose(int token) {
      haptic();
      widgetRef.read(gameProvider.notifier).chooseToken(token);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final square = constraints.maxWidth / boardSquares;
        return GestureDetector(
          excludeFromSemantics: true,
          onTapUp: canChoose
              ? (details) {
                  final picked = tappedToken(
                    match,
                    details.localPosition / square,
                    tapTargetSize / 2 / square,
                  );
                  if (picked != null) choose(picked);
                }
              : null,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: BoardPainter(detailed: true)),
                ),
              ),
              Positioned.fill(
                child: YardMarks(match, square: square, away: turn.awaySeats),
              ),
              if (legal.isNotEmpty)
                Positioned.fill(
                  child: PulseRings([
                    for (final id in legal) ?spots[id],
                  ], square: square),
                ),
              for (final MapEntry(key: id, value: spot) in inOrder)
                BoardToken(
                  key: ValueKey(id),
                  color: id.$1,
                  steps: match.seats[id.$1.index].tokens[id.$2],
                  spot: spot,
                  walk: id == mover ? walk : const [],
                  walkTime: wait,
                  square: square,
                  label:
                      '${id.$1.label} token ${id.$2 + 1}, ${placeName(match.seats[id.$1.index].tokens[id.$2])}',
                  onTap: canChoose && legal.contains(id)
                      ? () => choose(id.$2)
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }
}
