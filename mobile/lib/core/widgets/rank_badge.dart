import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// The place a finished player took, from 1 to 4.
class RankBadge extends StatelessWidget {
  const RankBadge(this.rank, {super.key});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: space6, vertical: space2),
      decoration: BoxDecoration(color: colors.subtle, borderRadius: corners),
      child: Text(
        const ['1st', '2nd', '3rd', '4th'][rank - 1],
        style: captionStyle.copyWith(color: colors.text),
      ),
    );
  }
}
