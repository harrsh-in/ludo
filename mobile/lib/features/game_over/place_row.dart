import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/rank_badge.dart';
import 'package:ludo/core/widgets/seat_row.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/engine/seat.dart';
import 'package:material_ui/material_ui.dart';

// One player's result, with a trophy for the winner.
class PlaceRow extends StatelessWidget {
  const PlaceRow(this.seat, {super.key});

  final Seat seat;

  @override
  Widget build(BuildContext context) => SeatRow(
    seatColor: seat.color,
    leading: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: space8,
      children: [
        if (seat.rank case final rank?) RankBadge(rank),
        SeatToken(seat.color, bot: seat.isBot),
      ],
    ),
    title: Text(seat.name, style: headingStyle),
    note: 'Cuts ${seat.captures} • 6s ${seat.sixes}',
    trailing: seat.rank == 1
        ? const Icon(Icons.emoji_events_outlined, size: largeIconSize)
        : null,
  );
}
