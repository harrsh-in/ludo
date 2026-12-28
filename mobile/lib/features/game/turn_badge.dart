import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/engine/seat.dart';
import 'package:material_ui/material_ui.dart';

// Whose turn it is, in the top bar.
class TurnBadge extends StatelessWidget {
  const TurnBadge(this.seat, {super.key});

  final Seat seat;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(space6, space4, space12, space4),
      decoration: seat.color.litBoxOn(colors.surface),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: space8,
        children: [
          SeatToken(seat.color, size: mediumIconSize),
          Flexible(
            child: Text(
              'Turn: ${seat.name}',
              style: headingStyle.copyWith(color: colors.text),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
