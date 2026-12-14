// Action region under the board (docs/design/system.md, compact match layout). It holds either the Roll button or one button per legal piece, never both, and Play again once the game is over. Piece buttons are the accessible path to every choice; board taps are optional.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board/board_view.dart';
import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../rules/engine.dart';
import 'labels.dart';
import 'move_outcome.dart';

/// Token indexes [seat] can move now. Empty when it is not that seat's move.
Set<int> moveChoices(GameState state, int seat) => {
  for (final action in legalActions(state))
    if (action is MoveAction && action.seat == seat) action.token,
};

class ActionRegion extends StatelessWidget {
  const ActionRegion({super.key, required this.state, required this.seat, this.onRoll, this.onMove, this.onPlayAgain});

  /// Height kept even when empty, so the board never jumps. Large text may grow it.
  static const double minHeight = 72;

  /// Widest piece button.
  static const double maxPieceWidth = 104;

  static const double gap = 8;

  final GameState state;

  /// Seat of the player holding this device.
  final int seat;
  final VoidCallback? onRoll;
  final ValueChanged<int>? onMove;

  /// Starts a new game. Offered once the game is over, until the results screen (M3-11) takes its place.
  final VoidCallback? onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final actions = legalActions(state).where((action) => action.seat == seat).toList();
    final Widget child;
    if (state.phase == Phase.ended && onPlayAgain != null) {
      child = CardButton(key: const ValueKey('play-again'), label: l.resultsPlayAgain, onPressed: onPlayAgain);
    } else if (actions.any((action) => action is RollAction)) {
      child = CardButton(key: const ValueKey('roll'), label: l.actionRoll, onPressed: onRoll);
    } else if (actions.isNotEmpty) {
      child = _pieceRow([for (final action in actions) (action as MoveAction).token]);
    } else {
      child = const SizedBox.shrink();
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight, minWidth: double.infinity),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: gap),
        child: Center(child: child),
      ),
    );
  }

  Widget _pieceRow(List<int> tokens) => LayoutBuilder(
    builder: (context, constraints) {
      final width = math.min(maxPieceWidth, (constraints.maxWidth - gap * (tokens.length - 1)) / tokens.length);
      // Equal heights even when one label shrinks to fit.
      return IntrinsicHeight(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            for (final token in tokens)
              SizedBox(
                width: width,
                child: _PieceButton(
                  key: ValueKey('move-$token'),
                  seat: seat,
                  token: token,
                  from: state.seats[seat].tokens[token],
                  to: moveTarget(state.seats[seat].tokens[token], state.die)!,
                  outcome: moveOutcome(state, token),
                  onPressed: onMove == null ? null : () => onMove!(token),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// A wide white card button on the cloth, like the board and the dice: Roll, and Play again once the game is over.
class CardButton extends StatelessWidget {
  const CardButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: BoardColours.surface,
        foregroundColor: BoardColours.ink,
        minimumSize: const Size(160, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

class _PieceButton extends StatelessWidget {
  const _PieceButton({
    super.key,
    required this.seat,
    required this.token,
    required this.from,
    required this.to,
    required this.outcome,
    required this.onPressed,
  });

  final int seat;
  final int token;
  final int from;
  final int to;
  final MoveOutcome outcome;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: BoardColours.ink,
        backgroundColor: BoardColours.surface,
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: BoardColours.ink, width: 1.5),
      ),
      child: Semantics(
        label: pieceChoiceLabel(l, seat, token, from, to, outcome),
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 28,
                child: TokenPiece(seat: seat, token: token),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  outcomeShort(l, outcome),
                  key: const ValueKey('outcome'),
                  maxLines: 1,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
