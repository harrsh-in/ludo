import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/widgets/pin_painter.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/swinging.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/game/turn_text.dart';
import 'package:material_ui/material_ui.dart';

// A corner beside the board: the pin of a seat and its die box. The die is in the box of the seat to play. A bouncing arrow asks a person to tap it.
class PlayerPanel extends ConsumerWidget {
  const PlayerPanel(
    this.turn,
    this.color, {
    required this.isCompact,
    super.key,
  });

  final Turn turn;
  final SeatColor color;
  final bool isCompact;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final Turn(:match, :phase, :die, :wait) = turn;
    final colors = context.colors;
    final isActive = color == match.activeSeat.color;
    final canRoll =
        isActive &&
        phase == TurnPhase.waitingForRoll &&
        !match.activeSeat.isBot;
    // The right corners mirror the left ones.
    final isRight = color == SeatColor.green || color == SeatColor.yellow;
    final box = isCompact ? compactDieBoxSize : dieBoxSize;
    return Tappable(
      onTap: canRoll ? widgetRef.read(gameProvider.notifier).roll : null,
      child: Semantics(
        label: isActive ? promptOf(turn) : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: isRight ? TextDirection.rtl : TextDirection.ltr,
          spacing: space6,
          children: [
            CustomPaint(
              size: loosePinBox.size * (box * 0.6),
              painter: PinPainter(color, hasRing: false),
            ),
            AnimatedContainer(
              duration: fadeDuration,
              width: box,
              height: box,
              alignment: Alignment.center,
              decoration: isActive
                  ? color.litBoxOn(colors.surface)
                  : BoxDecoration(
                      color: colors.surface,
                      borderRadius: corners,
                      border: Border.all(
                        color: colors.subtle,
                        width: activeOutlineWidth,
                      ),
                    ),
              child: isActive
                  ? DieView(
                      value: die,
                      rollTime: phase == TurnPhase.rolling ? wait : null,
                      size: isCompact ? compactDieSize : dieSize,
                    )
                  : null,
            ),
            if (canRoll)
              Swinging(
                builder: (context, value) => Transform.translate(
                  offset: Offset((isRight ? -space8 : space8) * value, 0),
                  child: Icon(
                    isRight ? Icons.arrow_right : Icons.arrow_left,
                    size: tapTargetSize,
                    color: colors.highlight,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
