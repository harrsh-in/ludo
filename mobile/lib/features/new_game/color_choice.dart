import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// One color of the color sheet. With no [onTap] it belongs to another player and is dimmed.
class ColorChoice extends StatelessWidget {
  const ColorChoice(
    this.seatColor, {
    required this.note,
    required this.selected,
    this.onTap,
    super.key,
  });

  final SeatColor seatColor;
  // Whose it is, or empty when it is free.
  final String note;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final choice = Container(
      padding: const EdgeInsets.symmetric(vertical: space8),
      decoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(
          color: selected ? colors.highlight : Colors.transparent,
          width: activeOutlineWidth,
        ),
      ),
      child: Column(
        spacing: space4,
        children: [
          SeatToken(seatColor),
          Text(seatColor.label, style: labelStyle),
          Text(
            note,
            style: tinyStyle.copyWith(color: colors.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
    return switch (onTap) {
      final onTap? => Tappable(onTap: onTap, child: choice),
      null => Opacity(opacity: 0.4, child: choice),
    };
  }
}
