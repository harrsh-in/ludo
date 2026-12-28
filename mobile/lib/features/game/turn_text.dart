import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';

// The words of a turn (docs/LUDO_UI_SPEC.md, screen 3).
const _noMoves = 'No move';
const _threeSixes = 'Three 6s! Turn lost';
String _isRolling(String name) => '$name is rolling...';

// The line beside the die.
String promptOf(Turn turn) {
  final Turn(:match, :phase, :outcome) = turn;
  final active = match.activeSeat;
  return switch (phase) {
    TurnPhase.waitingForRoll ||
    TurnPhase.rolling when active.isBot => _isRolling(active.name),
    TurnPhase.waitingForRoll => '${active.name} • Tap to roll',
    TurnPhase.rolling => 'Rolling...',
    TurnPhase.checkingMoves when outcome == RollOutcome.noMoves => _noMoves,
    TurnPhase.checkingMoves when outcome == RollOutcome.threeSixes =>
      _threeSixes,
    TurnPhase.checkingMoves || TurnPhase.moving => 'Moving...',
    TurnPhase.waitingForToken when active.isBot => '${active.name} picking...',
    TurnPhase.waitingForToken => 'Pick a token',
    TurnPhase.gameOver => 'Game Over',
  };
}

// What the status pill says as [now] follows [before]. A quiet note never takes the place of a message.
({String text, bool isQuiet})? pillOf(Turn before, Turn now) {
  final mover = before.match.activeSeatIndex;
  final hasMoved =
      before.phase == TurnPhase.moving && now.phase != TurnPhase.moving;
  final event = switch (now) {
    Turn(phase: TurnPhase.checkingMoves, outcome: RollOutcome.noMoves) =>
      _noMoves,
    Turn(phase: TurnPhase.checkingMoves, outcome: RollOutcome.threeSixes) =>
      _threeSixes,
    _
        when hasMoved &&
            now.match.seats[mover].captures >
                before.match.seats[mover].captures =>
      'Cut!',
    _
        when hasMoved &&
            now.phase == TurnPhase.waitingForRoll &&
            now.match.activeSeatIndex == mover =>
      'Roll again!',
    _ => null,
  };
  if (event != null) return (text: event, isQuiet: false);
  return now.phase == TurnPhase.waitingForRoll && now.match.activeSeat.isBot
      ? (text: _isRolling(now.match.activeSeat.name), isQuiet: true)
      : null;
}

// Where a token is, in words.
String placeName(int steps) => switch (steps) {
  yardSteps => 'Not out',
  homeSteps => 'Home',
  > lastSharedSteps => 'Home path ${steps - lastSharedSteps}',
  _ => 'Square ${steps + 1}',
};
