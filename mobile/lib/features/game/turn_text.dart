import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';

// The words of a turn (docs/LUDO_UI_SPEC.md, screen 3).
const gameOverTitle = 'Game Over';
const _noMoves = 'No move';
const _threeSixes = 'Three 6s! Turn lost';

// The line beside the die.
String promptOf(Turn turn) {
  final Turn(:match, :phase, :outcome, :isBotPlaying, :isMine) = turn;
  final active = match.activeSeat;
  return switch (phase) {
    TurnPhase.waitingForRoll ||
    TurnPhase.rolling when active.isBot => '${active.name} is rolling...',
    TurnPhase.waitingForRoll || TurnPhase.waitingForToken when isBotPlaying =>
      'A bot is playing for ${active.name}',
    TurnPhase.waitingForRoll || TurnPhase.waitingForToken
        when !isMine && !active.isBot =>
      'Waiting for ${active.name}',
    TurnPhase.waitingForRoll => '${active.name} • Tap to roll',
    TurnPhase.rolling => 'Rolling...',
    TurnPhase.checkingMoves when outcome == RollOutcome.noMoves => _noMoves,
    TurnPhase.checkingMoves when outcome == RollOutcome.threeSixes =>
      _threeSixes,
    TurnPhase.checkingMoves || TurnPhase.moving => 'Moving...',
    TurnPhase.waitingForToken when active.isBot => '${active.name} picking...',
    TurnPhase.waitingForToken => 'Pick a token',
    TurnPhase.gameOver => gameOverTitle,
  };
}

// What the status pill says as [now] follows [before].
String? pillOf(Turn? before, Turn now) {
  final Turn(:match, :phase, :outcome) = now;
  final seat = match.activeSeatIndex;
  // Online, a step is sent again when something else changes, and is told once.
  if (before?.phase == phase && before?.match.activeSeatIndex == seat) {
    return null;
  }
  // The turn has passed, or it is the first one on screen.
  if (phase == TurnPhase.waitingForRoll &&
      before?.match.activeSeatIndex != seat) {
    return "${match.activeSeat.name}'s turn";
  }
  return switch ((phase, outcome, before)) {
    (TurnPhase.checkingMoves, RollOutcome.noMoves, _) => _noMoves,
    (TurnPhase.checkingMoves, RollOutcome.threeSixes, _) => _threeSixes,
    (!= TurnPhase.moving, _, Turn(phase: TurnPhase.moving, match: final last))
        when match.seats[seat].captures > last.seats[seat].captures =>
      'Cut!',
    (TurnPhase.waitingForRoll, _, Turn(phase: TurnPhase.moving)) =>
      'Roll again!',
    _ => null,
  };
}

// Where a token is, in words.
String placeName(int steps) => switch (steps) {
  yardSteps => 'Not out',
  homeSteps => 'Home',
  > lastSharedSteps => 'Home path ${steps - lastSharedSteps}',
  _ => 'Square ${steps + 1}',
};
