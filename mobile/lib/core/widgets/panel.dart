import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// A surface in a flat frame, like the board: what panels, sheets and dialogs stand on.
BoxDecoration panelBox(AppColors colors) => BoxDecoration(
  color: colors.surface,
  borderRadius: corners,
  border: Border.all(color: colors.subtle, width: panelFrameWidth),
);

// One part of a screen, in a frame. A [note] stands at the end of the line of the [title].
class Panel extends StatelessWidget {
  const Panel({
    required this.children,
    this.title,
    this.note,
    this.spacing = space8,
    super.key,
  });

  // Only where it says more than the heading of the screen.
  final String? title;
  final String? note;
  final List<Widget> children;
  // Between the children.
  final double spacing;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(space8),
    decoration: panelBox(context.colors),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: space4),
            child: Row(
              spacing: space8,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: panelStyle),
                  ),
                ),
                if (note case final note?)
                  Text(
                    note,
                    style: labelStyle.copyWith(color: context.colors.muted),
                  ),
              ],
            ),
          ),
        ...children,
      ],
    ),
  );
}
