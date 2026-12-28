import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/engine/seat_color.dart';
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
    this.mySeat,
    this.isBotPlaying = false,
    this.awaySeats = const {},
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
  // Online, the seat of this phone. Null offline, where every person plays on it.
  final SeatColor? mySeat;
  // Online, the person ran out of time and a bot plays this turn for them.
  final bool isBotPlaying;
  // Online, the seats whose person is not connected.
  final Set<SeatColor> awaySeats;

  LudoMatch get latest => after ?? match;

  // What the roll under way leads to.
  RollOutcome? get outcome => latest.outcome;

  // Whether the turn is one to play on this phone.
  bool get isMine =>
      !match.activeSeat.isBot &&
      !isBotPlaying &&
      (mySeat == null || mySeat == match.activeSeat.color);

  // Whether a tap on the die counts.
  bool get canRoll =>
      phase == TurnPhase.waitingForRoll && isMine && wait == null;

  // Whether a tap on [token] counts.
  bool canChoose(int token) =>
      phase == TurnPhase.waitingForToken &&
      isMine &&
      match.legalMoves.containsKey(token);

  // How long the die rolls, while it does.
  Duration? get rollTime => phase == TurnPhase.rolling ? wait : null;
}
