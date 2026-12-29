import 'package:ludo/core/board_places.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/widgets/bot_icon.dart';
import 'package:ludo/core/widgets/rank_badge.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/swinging.dart';
import 'package:ludo/features/game/yard_blink_painter.dart';
import 'package:material_ui/material_ui.dart';

// A dark edge, so a white name reads on every yard.
const _outline = [
  Shadow(color: boardBorder, offset: Offset(1, 1)),
  Shadow(color: boardBorder, offset: Offset(-1, 1)),
  Shadow(color: boardBorder, offset: Offset(1, -1)),
  Shadow(color: boardBorder, offset: Offset(-1, -1)),
];

// What lies on the yards: the names with their bot and away marks, the places taken, and the blink of the yard whose turn it is.
class YardMarks extends StatelessWidget {
  const YardMarks(
    this.match, {
    required this.square,
    this.away = const {},
    super.key,
  });

  final LudoMatch match;
  // The size of one board square.
  final double square;
  // The seats whose person is not connected.
  final Set<SeatColor> away;

  Rect _scaled(Rect rect) =>
      Rect.fromPoints(rect.topLeft * square, rect.bottomRight * square);

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fromRect(
        rect: _scaled(yardRect(match.activeSeat.color)),
        child: Swinging(
          builder: (context, value) =>
              CustomPaint(painter: YardBlinkPainter(0.15 + 0.35 * value)),
        ),
      ),
      for (final seat in match.seats) ...[
        Positioned.fromRect(
          // At the outer edge: on top for the upper yards, below for the lower ones.
          rect: _scaled(switch (yardRect(seat.color)) {
            final yard when yard.top == 0 => yard.topLeft & const Size(6, 1),
            final yard =>
              yard.bottomLeft - const Offset(0, 1) & const Size(6, 1),
          }),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              spacing: square / 6,
              children: [
                if (seat.isBot)
                  BotIcon(
                    size: square * 0.7,
                    color: boardSurface,
                    outline: boardBorder,
                  )
                else if (away.contains(seat.color))
                  Icon(
                    Icons.wifi_off,
                    semanticLabel: awayWord,
                    size: square * 0.7,
                    color: boardSurface,
                    shadows: _outline,
                  ),
                Text(
                  seat.name,
                  // Part of the board, so it grows with the board and not with the text of the phone.
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: square * 0.7,
                    fontWeight: FontWeight.bold,
                    color: boardSurface,
                    shadows: _outline,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (seat.rank case final rank?)
          Positioned.fromRect(
            rect: _scaled(yardRect(seat.color).deflate(2)),
            child: FittedBox(child: RankBadge(rank)),
          ),
      ],
    ],
  );
}
