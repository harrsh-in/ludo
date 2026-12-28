import 'package:ludo/core/layout.dart';
import 'package:ludo/engine/board.dart';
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
    this.isLost = false,
    this.isRollAsked = false,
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
  // Online, the line is down, so no tap would reach the server.
  final bool isLost;
  // Online, this phone asked for a roll and the server has not told the number yet.
  final bool isRollAsked;

  LudoMatch get latest => after ?? match;

  // What the roll under way leads to.
  RollOutcome? get outcome => latest.outcome;

  // Whether the turn is one to play on this phone.
  bool get isMine =>
      !isLost &&
      !match.activeSeat.isBot &&
      !isBotPlaying &&
      (mySeat == null || mySeat == match.activeSeat.color);

  // Whether a tap on the die counts.
  bool get canRoll =>
      phase == TurnPhase.waitingForRoll &&
      isMine &&
      wait == null &&
      !isRollAsked;

  // Whether a tap on [token] counts.
  bool canChoose(int token) =>
      phase == TurnPhase.waitingForToken &&
      isMine &&
      match.legalMoves.containsKey(token);

  // How long the die rolls, while it does.
  Duration? get rollTime => phase == TurnPhase.rolling ? wait : null;

  // The step that moves [token] of the seat to play. Offline this is the move, online what the server is about to say.
  Turn startMove(int token) {
    final after = match.move(token);
    final from = match.activeSeat.tokens[token];
    // Leaving the yard is one step.
    final squares = from == yardSteps
        ? 1
        : after.seats[match.activeSeatIndex].tokens[token] - from;
    return Turn(
      match,
      TurnPhase.moving,
      after: after,
      token: token,
      die: die,
      wait: stepDuration * squares,
      mySeat: mySeat,
      awaySeats: awaySeats,
    );
  }

  Turn copyWith({Set<SeatColor>? awaySeats, bool? isLost, bool? isRollAsked}) =>
      Turn(
        match,
        phase,
        after: after,
        token: token,
        die: die,
        wait: wait,
        mySeat: mySeat,
        isBotPlaying: isBotPlaying,
        awaySeats: awaySeats ?? this.awaySeats,
        isLost: isLost ?? this.isLost,
        isRollAsked: isRollAsked ?? this.isRollAsked,
      );
}
