import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/menu_music.dart';
import 'package:ludo/core/sounds.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/how_to_play_button.dart';
import 'package:ludo/core/widgets/how_to_play_sheet.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/game_body.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn_badge.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:ludo/features/game/turn_sound.dart';
import 'package:ludo/features/game_over/game_over_screen.dart';
import 'package:material_ui/material_ui.dart';

// The match, and its result once it is over (docs/LUDO_UI_SPEC.md, screens 3 and 4).
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Bots wait while nobody can see them.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _save(ref.read(gameProvider).latest);
        ref.read(gameProvider.notifier).hold();
      },
      onShow: () => ref.read(gameProvider.notifier).release(),
    );
  }

  @override
  void dispose() {
    isGameUnderWay.value = false;
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      gameProvider.select((turn) => turn.latest),
      (_, match) => _save(match),
    );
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
        if (!didPop) _leave();
      },
      child: AnimatedSwitcher(
        duration: slideDuration,
        child: turn.phase == TurnPhase.gameOver
            ? GameOverScreen(
                turn.match,
                onPlayAgain: () => _playAgain(turn.match),
                onHome: _leave,
              )
            : AppScreen.fixed(
                appBar: BackBar(
                  TurnBadge(turn.match.activeSeat.color),
                  actions: [HowToPlayButton(onPressed: _showRules)],
                ),
                body: GameBody(turn),
              ),
      ),
    );
  }

  void _save(LudoMatch match) => saveMatchOrTell(context, ref, match);

  // The new match is saved first, as that is what the game is read from.
  void _playAgain(LudoMatch match) {
    _save(match.rematch());
    ref.invalidate(gameProvider);
    isGameUnderWay.value = false;
  }

  // Bots wait while the rules are read.
  Future<void> _showRules() async {
    final game = ref.read(gameProvider.notifier)..hold();
    await showHowToPlay(context);
    if (mounted) game.release();
  }

  // Save & Exit (UI spec section 7). A finished match has nothing to save, so it closes with no question.
  Future<void> _leave() async {
    final game = ref.read(gameProvider.notifier);
    final turn = ref.read(gameProvider);
    if (turn.phase != TurnPhase.gameOver) {
      game.hold();
      final isLeaving = await askToConfirm(
        context,
        title: 'Leave the game?',
        message: 'You can continue it from Home.',
        confirmLabel: 'Save & Exit',
      );
      if (!mounted) return;
      if (!isLeaving) return game.release();
      // Once more, in case a save failed earlier.
      _save(turn.latest);
    }
    context.goNamed(AppRoute.home.name);
  }
}
