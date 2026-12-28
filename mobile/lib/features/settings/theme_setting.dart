import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/theme_choice.dart';
import 'package:ludo/features/settings/setting_card.dart';
import 'package:material_ui/material_ui.dart';

class ThemeSetting extends ConsumerWidget {
  const ThemeSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) => SettingCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: space8,
      children: [
        const Text('Theme', style: headingStyle),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('Phone')),
            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
          ],
          selected: {widgetRef.watch(themeChoiceProvider)},
          onSelectionChanged: (modes) {
            haptic();
            saveOrTell(
              ScaffoldMessenger.of(context),
              () => widgetRef
                  .read(themeChoiceProvider.notifier)
                  .choose(modes.single),
            );
          },
        ),
      ],
    ),
  );
}
