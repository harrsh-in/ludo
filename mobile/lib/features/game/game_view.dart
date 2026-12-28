import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/menu_music.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/how_to_play_button.dart';
import 'package:ludo/features/game/game_body.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/turn_badge.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/game/turn_sound.dart';
import 'package:ludo/features/game_over/game_over_screen.dart';
import 'package:material_ui/material_ui.dart';

// The game of [gameProvider] on screen, and its result once it is over (docs/LUDO_UI_SPEC.md, screens 3 and 4). Offline and online share it.
class GameView extends ConsumerStatefulWidget {
  const GameView({
    required this.onBack,
    required this.onRules,
    required this.onPlayAgain,
    this.playAgainNote,
    this.header,
    this.actions = const [],
    super.key,
  });

  // Back, and Home of the result.
  final VoidCallback onBack;
  final VoidCallback onRules;
  // Null when this phone cannot start another game. [playAgainNote] then says who can.
  final VoidCallback? onPlayAgain;
  final String? playAgainNote;
  // Stays between the top bar and the board.
  final Widget? header;
  // Before the rules button.
  final List<Widget> actions;

  @override
  ConsumerState<GameView> createState() => _GameViewState();
}

class _GameViewState extends ConsumerState<GameView> {
  @override
  void dispose() {
    isGameUnderWay.value = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(gameProvider, (before, now) {
      if (soundOf(before, now) case final sound?) {
        playSound(sound, length: now.rollTime);
      }
      // A saved roll can end the game before any new one.
      if (now.phase case TurnPhase.rolling || TurnPhase.gameOver) {
        isGameUnderWay.value = true;
      }
    });
    final turn = ref.watch(gameProvider);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: AnimatedSwitcher(
        duration: slideDuration,
        child: turn.phase == TurnPhase.gameOver
            ? GameOverScreen(
                turn.match,
                onPlayAgain: widget.onPlayAgain,
                playAgainNote: widget.playAgainNote,
                onHome: widget.onBack,
              )
            : AppScreen.fixed(
                appBar: BackBar(
                  TurnBadge(turn.match.activeSeat),
                  actions: [
                    ...widget.actions,
                    HowToPlayButton(onPressed: widget.onRules),
                  ],
                ),
                body: Column(
                  children: [
                    ?widget.header,
                    Expanded(child: GameBody(turn)),
                  ],
                ),
              ),
      ),
    );
  }
}
