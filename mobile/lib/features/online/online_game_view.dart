import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:ludo/core/widgets/how_to_play_sheet.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/game_view.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/online/ask_to_leave.dart';
import 'package:ludo/features/online/remove_player_sheet.dart';
import 'package:ludo/features/online/room_provider.dart';
import 'package:ludo/features/online/turn_line.dart';
import 'package:material_ui/material_ui.dart';

// A game under way online: the Game screen with the time left, and what only the host can do.
class OnlineGameView extends ConsumerWidget {
  const OnlineGameView(this.matchId, {super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final (isHost, hasOthers, isLost) = widgetRef.watch(
      roomProvider(matchId).select(
        (room) => (
          room.isHost,
          room.people.any((person) => person.id != room.myId),
          room.isLost,
        ),
      ),
    );
    final isOver = widgetRef.watch(
      gameProvider.select((turn) => turn.phase == TurnPhase.gameOver),
    );
    return GameView(
      onBack: () => isOver
          ? context.goNamed(AppRoute.home.name)
          : askToLeave(
              context,
              widgetRef,
              matchId,
              message:
                  'Leave keeps your seat. With Leave for good, a bot takes it.',
            ),
      onRules: () => showHowToPlay(context),
      onPlayAgain: isHost && !isLost
          ? widgetRef.read(roomProvider(matchId).notifier).playAgain
          : null,
      // The result covers the line under the top bar, so it says itself that the line is down.
      playAgainNote: isLost
          ? reconnectingWords
          : isHost
          ? null
          : 'The host can start again.',
      header: TurnLine(matchId),
      actions: [
        if (isHost && hasOthers && !isLost)
          HapticIconButton(
            icon: Icons.person_remove_outlined,
            tooltip: removePlayerTitle,
            onPressed: () => showRemovePlayerSheet(context, widgetRef, matchId),
          ),
      ],
    );
  }
}
