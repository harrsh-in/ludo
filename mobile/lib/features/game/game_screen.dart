import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/menu_music.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/how_to_play_sheet.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/game_view.dart';
import 'package:ludo/features/game/local_game.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:material_ui/material_ui.dart';

// The game on this phone: saved as it goes, and held while nobody watches it.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late final AppLifecycleListener _lifecycle;

  LocalGame get _game => ref.read(gameProvider.notifier) as LocalGame;

  @override
  void initState() {
    super.initState();
    // Bots wait while nobody can see them.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _save(ref.read(gameProvider).latest);
        _game.hold();
      },
      onShow: () => _game.release(),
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
    final match = ref.watch(gameProvider.select((turn) => turn.match));
    return GameView(
      onBack: _leave,
      onRules: _showRules,
      onPlayAgain: () => _playAgain(match),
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
    final game = _game..hold();
    await showHowToPlay(context);
    if (mounted) game.release();
  }

  // Save & Exit (UI spec section 7). A finished match has nothing to save, so it closes with no question.
  Future<void> _leave() async {
    final game = _game;
    final turn = ref.read(gameProvider);
    if (turn.phase != TurnPhase.gameOver) {
      game.hold();
      final isLeaving = await askToConfirm(
        context,
        title: leaveQuestion,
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
