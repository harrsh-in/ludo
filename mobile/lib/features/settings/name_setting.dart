import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/name_form.dart';
import 'package:ludo/core/widgets/show_app_sheet.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/settings/setting_row.dart';
import 'package:material_ui/material_ui.dart';

const _changeName = 'Change name';

// The name of the profile. A tap changes it.
class NameSetting extends ConsumerWidget {
  const NameSetting({super.key});

  void _change(BuildContext context, WidgetRef widgetRef) {
    final messenger = ScaffoldMessenger.of(context);
    final notifier = widgetRef.read(playerNameProvider.notifier);
    final name = widgetRef.read(playerNameProvider);
    showAppSheet(
      context,
      title: _changeName,
      builder: (sheetContext) => NameForm(
        initialName: name,
        onSave: (newName) async {
          Navigator.pop(sheetContext);
          final name = newName.trim();
          if (await saveOrTell(messenger, () => notifier.save(name))) {
            await sendNewName(name);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) => Tappable(
    onTap: () => _change(context, widgetRef),
    child: SettingRow(
      'Your name',
      value: widgetRef.watch(playerNameProvider) ?? '',
      trailing: const Icon(
        Icons.edit_outlined,
        size: smallIconSize,
        semanticLabel: _changeName,
      ),
    ),
  );
}
