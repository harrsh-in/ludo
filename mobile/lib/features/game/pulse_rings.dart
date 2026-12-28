import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/features/game/swinging.dart';
import 'package:material_ui/material_ui.dart';

// The pulsing rings under the tokens that can be chosen: white inside a dark edge, so they show on every square. [spots] are in board squares.
class PulseRings extends StatelessWidget {
  const PulseRings(this.spots, {required this.square, super.key});

  final List<Rect> spots;
  final double square;

  @override
  Widget build(BuildContext context) => Swinging(
    builder: (context, value) => Stack(
      clipBehavior: Clip.none,
      children: [
        for (final spot in spots)
          Positioned.fromRect(
            rect: Rect.fromCircle(
              center: spot.center * square,
              radius: spot.width * square * (0.6 + 0.12 * value),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: boardSurface,
                border: Border.fromBorderSide(
                  BorderSide(color: boardBorder, width: activeOutlineWidth),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
