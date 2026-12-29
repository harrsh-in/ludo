import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// A setting in one row: its [label], above the [value] it has, and what changes it at the end.
class SettingRow extends StatelessWidget {
  const SettingRow(this.label, {required this.trailing, this.value, super.key});

  final String label;
  final String? value;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: tapTargetSize),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: space4),
      child: Row(
        spacing: space8,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: value == null
                      ? headingStyle
                      : captionStyle.copyWith(color: context.colors.muted),
                ),
                if (value case final value?)
                  Text(
                    value,
                    style: headingStyle,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    ),
  );
}
