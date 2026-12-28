import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/color_choice.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The four colors of the color sheet. A tap on a free one, or on the selected one, closes it.
class ColorRow extends StatelessWidget {
  const ColorRow({
    required this.selected,
    required this.takenBy,
    required this.onPick,
    super.key,
  });

  // The color of the player who picks.
  final SeatColor? selected;
  // The name of another player who has the color, or null.
  final String? Function(SeatColor color) takenBy;
  // Null is a tap on the selected color, which gives it back where that can be done.
  final ValueChanged<SeatColor?> onPick;

  @override
  Widget build(BuildContext context) {
    void pick(SeatColor? color) {
      onPick(color);
      Navigator.pop(context);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: space4,
      children: [
        for (final color in SeatColor.values)
          Expanded(
            child: switch (takenBy(color)) {
              final name? => ColorChoice(color, note: name, selected: false),
              null when color == selected => ColorChoice(
                color,
                note: 'Selected',
                selected: true,
                onTap: () => pick(null),
              ),
              null => ColorChoice(
                color,
                note: '',
                selected: false,
                onTap: () => pick(color),
              ),
            },
          ),
      ],
    );
  }
}
