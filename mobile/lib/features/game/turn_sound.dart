import 'package:ludo/core/sounds.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';

// The sound of the change from [before] to [now]: a throw that starts, or a move that ends with a cut or at home. The hops of a move sound in BoardToken.
Sound? soundOf(Turn? before, Turn now) {
  // Online, a step is sent again when something else changes.
  if (before?.phase == now.phase) return null;
  if (now.phase == TurnPhase.rolling) return Sound.roll;
  if (before case Turn(
    phase: TurnPhase.moving,
    :final match,
    after: final after?,
    :final token?,
  )) {
    final mover = match.activeSeatIndex;
    if (after.seats[mover].captures > match.seats[mover].captures) {
      return Sound.cut;
    }
    if (after.seats[mover].tokens[token] == homeSteps) return Sound.home;
  }
  return null;
}
