import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// The place a finished player took, from 1 to 4. The winner's stands out.
class RankBadge extends StatelessWidget {
  const RankBadge(this.rank, {super.key});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (fill, ink) = rank == 1
        ? (colors.highlight, colors.onHighlight)
        : (colors.subtle, colors.text);
    return Container(
      // One width for every place, so the rows of Game Over line up.
      constraints: const BoxConstraints(minWidth: space24 + space16),
      padding: const EdgeInsets.symmetric(horizontal: space6, vertical: space2),
      decoration: BoxDecoration(color: fill, borderRadius: corners),
      child: Text(
        const ['1st', '2nd', '3rd', '4th'][rank - 1],
        style: captionStyle.copyWith(color: ink),
        textAlign: TextAlign.center,
      ),
    );
  }
}
