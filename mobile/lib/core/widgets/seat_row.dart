import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The row of one seat: who sits there and what is said about them. It is lit in the color of the seat, once there is one.
class SeatRow extends StatelessWidget {
  const SeatRow({
    required this.leading,
    required this.title,
    this.seatColor,
    this.note = '',
    this.trailing,
    this.isQuiet = false,
    super.key,
  });

  final Widget leading;
  final Widget title;
  final SeatColor? seatColor;
  final String note;
  final Widget? trailing;
  // With no color: a flat fill, for a seat that nothing can be done with.
  final bool isQuiet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: space8, vertical: space4),
      decoration:
          seatColor?.litBoxOn(colors.surface) ??
          (isQuiet
              ? BoxDecoration(color: colors.subtle, borderRadius: corners)
              : outlinedBox(colors)),
      child: Row(
        spacing: space8,
        children: [
          leading,
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                if (note.isNotEmpty)
                  Text(note, style: captionStyle.copyWith(color: colors.muted)),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
