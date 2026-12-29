import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The one mark of a bot.
const botIcon = Icons.smart_toy_outlined;

// A player at a glance. With a color it is a game piece, without one a ring. A robot marks a bot and a plus a color still to pick, so color is never the only sign.
class SeatToken extends StatelessWidget {
  const SeatToken(
    this.seatColor, {
    this.bot = false,
    this.size = seatTokenSize,
    super.key,
  });

  final SeatColor? seatColor;
  final bool bot;
  // The piece is drawn in one size and scaled to this one, or to the space it is given.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final paint = seatColor?.paint;
    // The accent marks what to tap next.
    final ring = bot ? colors.muted : colors.highlight;
    final piece = Container(
      width: seatTokenSize,
      height: seatTokenSize,
      // The dark stroke shows on light surfaces, the white ring inside it on dark ones.
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: paint == null ? null : boardBorder,
        border: paint == null
            ? Border.all(color: ring, width: boldOutlineWidth)
            : null,
      ),
      padding: const EdgeInsets.all(outlineWidth),
      child: paint == null
          ? Icon(
              bot ? botIcon : Icons.add,
              size: smallIconSize,
              color: bot ? colors.muted : colors.text,
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: paint,
                border: Border.all(
                  color: boardSurface,
                  width: boldOutlineWidth,
                ),
              ),
              child: bot
                  ? Icon(
                      botIcon,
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
    return SizedBox.square(
      dimension: size,
      child: FittedBox(child: piece),
    );
  }
}
