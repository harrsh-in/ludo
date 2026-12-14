// Action region under the board (docs/design/system.md, compact match layout). It holds either the Roll button or one button per legal piece, never both, and nothing once the game is over. Piece buttons are the accessible path to every choice; board taps are optional.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board/board_view.dart';
import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../lacquer.dart';
import '../rules/engine.dart';
import 'labels.dart';
import 'move_outcome.dart';
import 'seat_panel.dart' show DieFacePainter;

/// Token indexes [seat] can move now. Empty when it is not that seat's move.
Set<int> moveChoices(GameState state, int seat) => {
  for (final action in legalActions(state))
    if (action is MoveAction && action.seat == seat) action.token,
};

class ActionRegion extends StatelessWidget {
  const ActionRegion({super.key, required this.state, required this.seat, this.onRoll, this.onMove});

  /// Height kept even when empty, so the board never jumps. Large text may grow it.
  static const double minHeight = 72;

  /// Widest piece button.
  static const double maxPieceWidth = 104;

  static const double gap = 8;

  final GameState state;

  /// Seat of the player holding this device; in pass-and-play, the human seat to move.
  final int seat;
  final VoidCallback? onRoll;
  final ValueChanged<int>? onMove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final actions = legalActions(state).where((action) => action.seat == seat).toList();
    final Widget child;
    if (actions.any((action) => action is RollAction)) {
      final style = homeStyles[seat];
      child = CardButton(
        key: const ValueKey('roll'),
        label: l.actionRoll,
        onPressed: onRoll,
        colour: style.colour,
        lip: style.lip,
        labelColour: style.label,
        leading: SizedBox.square(
          dimension: 30,
          child: CustomPaint(painter: DieFacePainter(face: 5, colour: style.lip)),
        ),
      );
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

/// A wide lacquered block: Roll in the colour of the seat to roll, and Play again on the results. White with ink when no colour is given.
class CardButton extends StatelessWidget {
  const CardButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.colour = BoardColours.surface,
    this.lip = BoardColours.cardLip,
    this.labelColour = BoardColours.ink,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color colour;
  final Color lip;
  final Color labelColour;

  /// Seen only, before the label.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final leading = this.leading;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200),
      child: LacquerBlock(
        onPressed: onPressed,
        colour: colour,
        lip: lip,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: [
            if (leading != null) ExcludeSemantics(child: leading),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: labelColour, letterSpacing: 0.3),
              ),
            ),
          ],
        ),
      ),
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
    final style = homeStyles[seat];
    return LacquerBlock(
      onPressed: onPressed,
      lip: style.lip,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Semantics(
        label: pieceChoiceLabel(l, seat, token, from, to, outcome),
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 32,
                child: TokenPiece(seat: seat, token: token),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  outcomeShort(l, outcome),
                  key: const ValueKey('outcome'),
                  maxLines: 1,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: BoardColours.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
