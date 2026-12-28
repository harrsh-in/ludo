import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:material_ui/material_ui.dart';

// A seat nobody has joined.
class OpenSeatRow extends StatelessWidget {
  const OpenSeatRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: space12),
      decoration: BoxDecoration(color: colors.subtle, borderRadius: corners),
      child: Row(
        spacing: space12,
        children: [
          const SeatToken(null, bot: true),
          Expanded(
            child: Text(
              'A bot joins at start',
              style: labelStyle.copyWith(color: colors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
