import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/online/server_message.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/features/online/room_provider.dart';
import 'package:ludo/features/online/time_bar.dart';
import 'package:material_ui/material_ui.dart';

// The line under the top bar of an online game. Its height is fixed, so the board never moves.
class TurnLine extends ConsumerWidget {
  const TurnLine(this.matchId, {super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final (game, isLost) = widgetRef.watch(
      roomProvider(matchId).select((room) => (room.game, room.isLost)),
    );
    final words = switch (game) {
      _ when isLost => reconnectingWords,
      TurnMessage(isBotPlaying: true) => 'A bot is playing this turn',
      _ => null,
    };
    return Container(
      height: space24,
      padding: const EdgeInsets.symmetric(horizontal: sidePadding),
      alignment: Alignment.center,
      // Larger text than this would not fit the line.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: switch (game) {
          _ when words != null => Text(
            words,
            style: captionStyle.copyWith(color: context.colors.muted),
            maxLines: 1,
          ),
          // A new bar for each message, which holds the time as the server counts it.
          TurnMessage(:final timeLeft?) => TimeBar(
            timeLeft,
            key: ObjectKey(game),
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}
