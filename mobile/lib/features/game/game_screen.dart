import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/match_stand_in.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:material_ui/material_ui.dart';

// The match (docs/LUDO_UI_SPEC.md, screen 3). The board and the die replace the stand-in in step 3.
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
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      gameProvider.select((turn) => turn.latest),
      (_, match) => _save(match),
    );
    final turn = ref.watch(gameProvider);
    final canRoll =
        turn.phase == TurnPhase.waitingForRoll && !turn.match.activeSeat.isBot;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: AppScreen(
        appBar: const BackBar('Game'),
        footer: MainButton(
          'Roll',
          onPressed: canRoll ? ref.read(gameProvider.notifier).roll : null,
        ),
        children: [MatchStandIn(turn)],
      ),
    );
  }

  void _save(LudoMatch match) => saveMatchOrTell(context, ref, match);

  // Save & Exit (UI spec section 7). A finished match has nothing to save, so it closes with no question.
  Future<void> _leave() async {
    final game = ref.read(gameProvider.notifier);
    final turn = ref.read(gameProvider);
    if (turn.phase != TurnPhase.gameOver) {
      game.hold();
      final isLeaving = await askToConfirm(
        context,
        title: 'Leave the match?',
        message: 'You can resume it from Home.',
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
