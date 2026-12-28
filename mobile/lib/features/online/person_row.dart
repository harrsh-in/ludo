import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/person.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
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
    final colors = context.colors;
    final row = Container(
      constraints: const BoxConstraints(minHeight: buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: space12),
      decoration: outlinedBox(colors),
      child: Row(
        spacing: space12,
        children: [
          SeatToken(person.color),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person.name,
                  style: headingStyle,
                  overflow: TextOverflow.ellipsis,
                ),
                if (note.isNotEmpty)
                  Text(note, style: captionStyle.copyWith(color: colors.muted)),
              ],
            ),
          ),
          if (onRemove case final onRemove?)
            HapticIconButton(
              icon: Icons.close,
              tooltip: 'Remove ${person.name}',
              onPressed: onRemove,
            ),
        ],
      ),
    );
    return onTap == null ? row : Tappable(onTap: onTap, child: row);
  }
}
