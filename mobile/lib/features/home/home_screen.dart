import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/board_mark.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:ludo/core/widgets/how_to_play_button.dart';
import 'package:ludo/core/widgets/how_to_play_sheet.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/home/home_die.dart';
import 'package:ludo/features/home/online_card.dart';
import 'package:ludo/features/home/resume_card.dart';
import 'package:ludo/features/online/my_match_provider.dart';
import 'package:ludo/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final match = widgetRef.watch(savedMatchProvider);
    final online = widgetRef.watch(myMatchProvider).value;
    final buttons = [
      MainButton(
        'Play Now',
        secondary: match != null,
        onPressed: () => context.pushNamed(AppRoute.newGame.name),
      ),
      if (online != null)
        OnlineCard(online)
      else
        MainButton(
          playOnlineTitle,
          secondary: true,
          onPressed: () => context.pushNamed(AppRoute.online.name),
        ),
    ];
    return AppScreen(
      appBar: AppBar(
        actions: [
          HapticIconButton(
            icon: Icons.settings_outlined,
            tooltip: settingsTitle,
            onPressed: () => context.pushNamed(AppRoute.settings.name),
          ),
          HowToPlayButton(onPressed: () => showHowToPlay(context)),
        ],
      ),
      children: [
        const BoardMark(die: HomeDie()),
        const Text(appName, style: displayStyle),
        Text(
          widgetRef.watch(playerNameProvider) ?? '',
          style: headingStyle,
          overflow: TextOverflow.ellipsis,
        ),
        if (match == null)
          ...buttons
        else ...[
          ResumeCard(match),
          // Side by side under the card, so Home still fits with no scrolling.
          Row(
            spacing: space12,
            children: [for (final button in buttons) Expanded(child: button)],
          ),
        ],
      ],
    );
  }
}
