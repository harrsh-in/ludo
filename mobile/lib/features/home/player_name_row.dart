import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/name_form.dart';
import 'package:ludo/core/widgets/show_app_sheet.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:material_ui/material_ui.dart';

// The name of the profile. A tap changes it.
class PlayerNameRow extends ConsumerWidget {
  const PlayerNameRow({super.key});

  void _change(BuildContext context, WidgetRef widgetRef) {
    final messenger = ScaffoldMessenger.of(context);
    final notifier = widgetRef.read(playerNameProvider.notifier);
    final name = widgetRef.read(playerNameProvider);
    showAppSheet(
      context,
      title: 'Change name',
      builder: (sheetContext) => NameForm(
        initialName: name,
        onSave: (newName) {
          Navigator.pop(sheetContext);
          saveOrTell(messenger, () => notifier.save(newName));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) => Tappable(
    onTap: () => _change(context, widgetRef),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: tapTargetSize),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: space8,
        children: [
          Flexible(
            child: Text(
              widgetRef.watch(playerNameProvider) ?? '',
              style: headingStyle,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(
            Icons.edit_outlined,
            size: smallIconSize,
            semanticLabel: 'Change name',
          ),
        ],
      ),
    ),
  );
}
