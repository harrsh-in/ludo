// English labels for the match screen. M3-05 moves these into the localized string table under the keys named in docs/design/system.md.

import '../board/homes.dart';
import '../rules/engine.dart';
import 'move_outcome.dart';

const String rollLabel = 'Roll';

/// Key results.playAgain.
const String playAgainLabel = 'Play again';

/// Keys turn.roll, turn.choosePiece, turn.waiting, turn.otherRolled and turn.gameOver, for the turn bar of the player at [viewSeat].
String turnLabel(GameState state, int viewSeat) {
  if (state.phase == Phase.ended) return 'Game over';
  if (state.turn == viewSeat) {
    return state.phase == Phase.roll ? 'Your turn to roll' : 'You rolled ${state.die}. Choose a piece';
  }
  final name = homeStyles[state.turn].name;
  return state.phase == Phase.roll ? '$name’s turn' : '$name rolled ${state.die}';
}

/// Key turn.secondsLeft.
String secondsLeftLabel(int seconds) => seconds == 1 ? '1 second left' : '$seconds seconds left';

/// A position in the player's own count: yard, start, square 1–55 along their path, then home.
String placeName(int position) => switch (position) {
  Board.yard => 'yard',
  0 => 'start',
  Board.home => 'home',
  _ => 'square $position',
};

/// Keys outcome.*: the word on a piece button saying what the move does.
String outcomeShort(MoveOutcome outcome) => switch (outcome) {
  MoveOutcome.sentBack => 'Sent back',
  MoveOutcome.capture => 'Capture',
  MoveOutcome.home => 'Home',
  MoveOutcome.out => 'Out',
  MoveOutcome.safe => 'Safe',
  MoveOutcome.plain => 'Move',
};

/// Key piece.choice: "{colour} {number}, {from} to {to}", then what the move does when the places alone do not say it.
String pieceChoiceLabel(int seat, int token, int from, int to, [MoveOutcome outcome = MoveOutcome.plain]) {
  final choice = '${homeStyles[seat].name} ${token + 1}, ${placeName(from)} to ${placeName(to)}';
  return switch (outcome) {
    MoveOutcome.sentBack => '$choice, sent back to its yard',
    MoveOutcome.capture => '$choice, captures a piece',
    MoveOutcome.safe => '$choice, safe square',
    MoveOutcome.home || MoveOutcome.out || MoveOutcome.plain => choice,
  };
}
