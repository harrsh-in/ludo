import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/rank_badge.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/engine/seat.dart';
import 'package:material_ui/material_ui.dart';

// One player's result, with a trophy for the winner.
class PlaceRow extends StatelessWidget {
  const PlaceRow(this.seat, {super.key});

  final Seat seat;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      // The winner's row is outlined in the accent.
      decoration: seat.rank == 1
          ? outlinedBox(colors).copyWith(
              border: Border.all(
                color: colors.highlight,
                width: activeOutlineWidth,
              ),
            )
          : outlinedBox(colors),
      padding: const EdgeInsets.symmetric(
        horizontal: space12,
        vertical: space8,
      ),
      child: Row(
        spacing: space12,
        children: [
          if (seat.rank case final rank?) RankBadge(rank),
          SeatToken(seat.color, bot: seat.isBot),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(seat.name, style: headingStyle),
                Text(
                  'Cuts ${seat.captures} • 6s ${seat.sixes}',
                  style: captionStyle.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          if (seat.rank == 1)
            const Icon(Icons.emoji_events_outlined, size: largeIconSize),
        ],
      ),
    );
  }
}
