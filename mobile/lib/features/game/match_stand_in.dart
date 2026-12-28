import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/stand_in_seat.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:material_ui/material_ui.dart';

// The match in words, until step 3 builds the board and the die and this goes away.
class MatchStandIn extends ConsumerWidget {
  const MatchStandIn(this.turn, {super.key});

  final Turn turn;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final Turn(:match, :phase, :die) = turn;
    final active = match.activeSeat;
    // The prompts of the dice tray and the status pill (docs/LUDO_UI_SPEC.md, screen 3).
    final prompt = switch (phase) {
      TurnPhase.waitingForRoll when active.isBot => '${active.name} rolling...',
      TurnPhase.waitingForRoll => 'Tap to roll',
      TurnPhase.rolling => 'Rolling...',
      TurnPhase.checkingMoves when turn.outcome == RollOutcome.noMoves =>
        'No legal moves',
      TurnPhase.checkingMoves when turn.outcome == RollOutcome.threeSixes =>
        'Three 6s — turn forfeited!',
      TurnPhase.checkingMoves || TurnPhase.moving => 'Moving...',
      TurnPhase.waitingForToken when active.isBot =>
        '${active.name} choosing...',
      TurnPhase.waitingForToken => 'Choose a token',
      TurnPhase.gameOver => 'Game Over',
    };
    return Column(
      spacing: space12,
      children: [
        Text('Turn: ${active.name}', style: headingStyle),
        Text(
          die == null || phase == TurnPhase.rolling ? 'Die: -' : 'Die: $die',
          style: titleStyle,
        ),
        Text(prompt, style: rowStyle),
        if (phase == TurnPhase.waitingForToken && !active.isBot)
          for (final token in match.legalMoves.keys)
            MainButton(
              'Move token ${token + 1} (${placeOf(active.tokens[token])})',
              secondary: true,
              onPressed: () =>
                  widgetRef.read(gameProvider.notifier).chooseToken(token),
            ),
        for (final seat in match.seats) StandInSeat(seat),
      ],
    );
  }
}
