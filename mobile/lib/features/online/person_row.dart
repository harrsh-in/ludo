import 'package:ludo/core/online/person.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:ludo/core/widgets/seat_row.dart';
import 'package:ludo/core/widgets/seat_token.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:material_ui/material_ui.dart';

// One person of an online game: color, name, and what [note] says about them.
class PersonRow extends StatelessWidget {
  const PersonRow(
    this.person, {
    this.note = '',
    this.onTap,
    this.onRemove,
    super.key,
  });

  final Person person;
  final String note;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final row = SeatRow(
      leading: SeatToken(person.color),
      seatColor: person.color,
      title: Text(
        person.name,
        style: headingStyle,
        overflow: TextOverflow.ellipsis,
      ),
      note: note,
      trailing: switch (onRemove) {
        final onRemove? => HapticIconButton(
          icon: Icons.close,
          tooltip: 'Remove ${person.name}',
          destructive: true,
          onPressed: onRemove,
        ),
        null => null,
      },
    );
    return onTap == null ? row : Tappable(onTap: onTap, child: row);
  }
}
