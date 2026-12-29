import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/start_words.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/new_game/new_game_provider.dart';
import 'package:ludo/features/new_game/player_row.dart';
import 'package:material_ui/material_ui.dart';

// Who plays (docs/LUDO_UI_SPEC.md, screen 2).
class NewGameScreen extends ConsumerWidget {
  const NewGameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final canStart = widgetRef.watch(
      newGameProvider.select((game) => game.canStart),
    );
    return AppScreen(
      appBar: const BackBar(Text('New Game')),
      footer: Column(
        spacing: space8,
        children: [
          if (!canStart)
            Text(
              colorNeededWords,
              style: captionStyle.copyWith(color: context.colors.muted),
              textAlign: TextAlign.center,
            ),
          MainButton(
            startGameLabel,
            onPressed: canStart ? () => _start(context, widgetRef) : null,
          ),
        ],
      ),
      children: [
        Panel(
          children: [
            for (var index = 0; index < SeatColor.values.length; index++)
              PlayerRow(index),
          ],
        ),
      ],
    );
  }

  // The saved match is what the Game screen opens. It takes the place of an earlier one (rules section 9).
  void _start(BuildContext context, WidgetRef widgetRef) {
    final match = LudoMatch.start(widgetRef.read(newGameProvider).seats);
    saveMatchOrTell(context, widgetRef, match);
    context.pushNamed(AppRoute.game.name);
  }
}
