import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/switch_notifier.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/settings/setting_row.dart';
import 'package:material_ui/material_ui.dart';

// A setting that is on or off. A tap anywhere on its row changes it.
class SwitchSetting extends ConsumerWidget {
  const SwitchSetting(this.label, this.provider, {super.key});

  final String label;
  final NotifierProvider<SwitchNotifier, bool> provider;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final isOn = widgetRef.watch(provider);
    void turn(bool isOn) => saveOrTell(
      ScaffoldMessenger.of(context),
      () => widgetRef.read(provider.notifier).turn(isOn: isOn),
    );
    return MergeSemantics(
      child: Tappable(
        onTap: () => turn(!isOn),
        child: SettingRow(
          label,
          trailing: Switch(
            value: isOn,
            onChanged: (isOn) {
              haptic();
              turn(isOn);
            },
          ),
        ),
      ),
    );
  }
}
