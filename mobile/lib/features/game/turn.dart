import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/features/game/turn_phase.dart';

// What the game screen shows at one moment.
class Turn {
  const Turn(
    this.match,
    this.phase, {
    this.after,
    this.token,
    this.die,
    this.wait,
  });

  // The match as shown: a roll or a move under way has not changed it yet.
  final LudoMatch match;
  final TurnPhase phase;
  // The result of that roll or move, decided and saved before it is shown.
  final LudoMatch? after;
  // The token that is moving.
  final int? token;
  // The face of the die.
  final int? die;
  // How long this step lasts, for the timer and the animations. Null while it waits for a tap.
  final Duration? wait;

  LudoMatch get latest => after ?? match;

  // What the roll under way leads to.
  RollOutcome? get outcome => latest.outcome;

  // Whether a tap on the die counts.
  bool get canRoll =>
      phase == TurnPhase.waitingForRoll &&
      !match.activeSeat.isBot &&
      wait == null;

  // How long the die rolls, while it does.
  Duration? get rollTime => phase == TurnPhase.rolling ? wait : null;
}
