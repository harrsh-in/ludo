import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/seat_row.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:material_ui/material_ui.dart';

// The seats nobody has joined, as one row.
class OpenSeatRow extends StatelessWidget {
  const OpenSeatRow({super.key});

  @override
  Widget build(BuildContext context) => SeatRow(
    leading: const SeatToken(null, bot: true),
    isQuiet: true,
    title: Text(
      'Bots take the empty seats',
      style: labelStyle.copyWith(color: context.colors.muted),
    ),
  );
}
