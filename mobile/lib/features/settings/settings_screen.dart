import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:ludo/features/settings/delete_profile_setting.dart';
import 'package:ludo/features/settings/name_setting.dart';
import 'package:ludo/features/settings/play_games_setting.dart';
import 'package:ludo/features/settings/privacy_setting.dart';
import 'package:ludo/features/settings/switch_setting.dart';
import 'package:ludo/features/settings/theme_setting.dart';
import 'package:material_ui/material_ui.dart';

const settingsTitle = 'Settings';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) => AppScreen(
    appBar: const BackBar(Text(settingsTitle)),
    children: [
      Panel(
        children: [
          const NameSetting(),
          if (widgetRef.watch(isPlayGamesSignedInProvider).value case false)
            const PlayGamesSetting(),
        ],
      ),
      Panel(
        children: [
          SwitchSetting('Sound', soundProvider),
          SwitchSetting('Vibration', hapticsProvider),
          const ThemeSetting(),
        ],
      ),
      Panel(
        children: [
          const PrivacySetting(),
          if (widgetRef.watch(hasProfileProvider).value ?? false)
            const DeleteProfileSetting(),
        ],
      ),
    ],
  );
}
