import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/online/server_message.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/online/lobby_view.dart';
import 'package:ludo/features/online/online_game.dart';
import 'package:ludo/features/online/online_game_view.dart';
import 'package:ludo/features/online/room_provider.dart';
import 'package:material_ui/material_ui.dart';

// One online game: its lobby, then the game itself. It closes when the game ends for this phone.
class MatchScreen extends ConsumerWidget {
  const MatchScreen(this.matchId, {super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final provider = roomProvider(matchId);
    widgetRef.listen(provider.select((room) => room.end), (_, end) {
      if (end == null) return;
      if (end.words case final words?) {
        tell(ScaffoldMessenger.of(context), words);
      }
      context.goNamed(AppRoute.home.name);
    });
    widgetRef.listen(provider.select((room) => room.error), (_, error) {
      if (error != null) {
        tell(ScaffoldMessenger.of(context), onlineWords(error.code));
      }
    });
    final (lobby, isPlaying, isLost) = widgetRef.watch(
      provider.select(
        (room) => switch (room.game) {
          final LobbyMessage lobby => (lobby, false, false),
          TurnMessage() => (null, true, false),
          null => (null, false, room.isLost),
        },
      ),
    );
    if (lobby != null) return LobbyView(matchId, lobby);
    if (isPlaying) {
      return ProviderScope(
        overrides: [gameProvider.overrideWith(() => OnlineGame(matchId))],
        child: OnlineGameView(matchId),
      );
    }
    return AppScreen(
      appBar: const BackBar(Text(onlineTitle)),
      children: [
        Text(
          isLost ? reconnectingWords : 'Connecting...',
          style: headingStyle.copyWith(color: context.colors.muted),
        ),
      ],
    );
  }
}
