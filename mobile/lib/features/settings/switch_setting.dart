import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/switch_notifier.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// A setting that is on or off.
class SwitchSetting extends ConsumerWidget {
  const SwitchSetting(this.label, this.provider, {super.key});

  final String label;
  final NotifierProvider<SwitchNotifier, bool> provider;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) => Material(
    // The panel is drawn above the Material of the screen, and a tile paints on the nearest one.
    type: MaterialType.transparency,
    child: SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: space4),
      title: Text(label, style: headingStyle),
      value: widgetRef.watch(provider),
      onChanged: (isOn) {
        haptic();
        saveOrTell(
          ScaffoldMessenger.of(context),
          () => widgetRef.read(provider.notifier).turn(isOn: isOn),
        );
      },
    ),
  );
}
