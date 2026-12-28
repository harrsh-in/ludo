import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat.dart';
import 'package:material_ui/material_ui.dart';

// Where a token is, in words.
String placeOf(int steps) => switch (steps) {
  yardSteps => 'Yard',
  homeSteps => 'Home',
  > lastSharedSteps => 'Column ${steps - lastSharedSteps}',
  _ => 'Square ${steps + 1}',
};

// One player of MatchStandIn. Goes away with it in step 3.
class StandInSeat extends StatelessWidget {
  const StandInSeat(this.seat, {super.key});

  final Seat seat;

  @override
  Widget build(BuildContext context) => Row(
    spacing: space12,
    children: [
      SeatToken(seat.color, bot: seat.isBot),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              seat.rank == null
                  ? seat.name
                  : '${seat.name}, place ${seat.rank}',
              style: rowStyle,
            ),
            Text(seat.tokens.map(placeOf).join(', '), style: captionStyle),
            Text(
              'Captures ${seat.captures}, 6s ${seat.sixes}',
              style: captionStyle,
            ),
          ],
        ),
      ),
    ],
  );
}
