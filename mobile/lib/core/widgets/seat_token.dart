import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// A player at a glance. With a color it is a game piece, without one a ring. A robot marks a bot and a plus a color still to pick, so color is never the only sign.
class SeatToken extends StatelessWidget {
  const SeatToken(this.seatColor, {this.bot = false, super.key});

  final SeatColor? seatColor;
  final bool bot;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final paint = seatColor?.paint;
    // The accent marks what to tap next.
    final ring = bot ? colors.muted : colors.highlight;
    return Container(
      width: seatTokenSize,
      height: seatTokenSize,
      // The dark stroke shows on light surfaces, the white ring inside it on dark ones.
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: paint == null ? null : boardBorder,
        border: paint == null
            ? Border.all(color: ring, width: activeOutlineWidth)
            : null,
      ),
      padding: const EdgeInsets.all(outlineWidth),
      child: paint == null
          ? Icon(
              bot ? Icons.smart_toy_outlined : Icons.add,
              size: smallIconSize,
              color: bot ? colors.muted : colors.text,
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: paint,
                border: Border.all(
                  color: boardSurface,
                  width: activeOutlineWidth,
                ),
              ),
              child: bot
                  ? Icon(
                      Icons.smart_toy_outlined,
                      size: smallIconSize,
                      color:
                          ThemeData.estimateBrightnessForColor(paint) ==
                              Brightness.dark
                          ? boardSurface
                          : boardBorder,
                    )
                  : const SizedBox.expand(),
            ),
    );
  }
}
