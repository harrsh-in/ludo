// Match screen labels built from the localized string table (lib/l10n/app_en.arb; keys in docs/design/system.md). Game state stays in identifiers; only these functions turn it into words.

import '../l10n/app_localizations.dart';
import '../rules/engine.dart';
import 'move_outcome.dart';

/// Keys colour.*: the seat's colour name.
String colourName(AppLocalizations l, int seat) => switch (seat) {
  0 => l.colourRed,
  1 => l.colourGreen,
  2 => l.colourYellow,
  3 => l.colourBlue,
  _ => throw RangeError.range(seat, 0, Board.seats - 1, 'seat'),
};

/// Keys turn.roll, turn.choosePiece, turn.waiting, turn.otherRolled and turn.gameOver, for the turn bar of the player at [viewSeat].
String turnLabel(AppLocalizations l, GameState state, int viewSeat) {
  if (state.phase == Phase.ended) return l.turnGameOver;
  if (state.turn == viewSeat) {
    return state.phase == Phase.roll ? l.turnRoll : l.turnChoosePiece(state.die);
  }
  final name = colourName(l, state.turn);
  return state.phase == Phase.roll ? l.turnWaiting(name) : l.turnOtherRolled(name, state.die);
}

/// Keys place.*: a position in the player's own count: yard, start, square 1–55 along their path, then home.
String placeName(AppLocalizations l, int position) => switch (position) {
  Board.yard => l.placeYard,
  0 => l.placeStart,
  Board.home => l.placeHome,
  _ => l.placeSquare(position),
};

/// Keys outcome.*: the word on a piece button saying what the move does.
String outcomeShort(AppLocalizations l, MoveOutcome outcome) => switch (outcome) {
  MoveOutcome.sentBack => l.outcomeSentBack,
  MoveOutcome.capture => l.outcomeCapture,
  MoveOutcome.home => l.outcomeHome,
  MoveOutcome.out => l.outcomeOut,
  MoveOutcome.safe => l.outcomeSafe,
  MoveOutcome.plain => l.outcomeMove,
};

/// Keys piece.choice and piece.choiceOutcome: "{colour} {number}, {from} to {to}", then what the move does when the places alone do not say it.
String pieceChoiceLabel(AppLocalizations l, int seat, int token, int from, int to, [MoveOutcome outcome = MoveOutcome.plain]) {
  final colour = colourName(l, seat);
  final number = token + 1;
  final (fromName, toName) = (placeName(l, from), placeName(l, to));
  return switch (outcome) {
    MoveOutcome.sentBack || MoveOutcome.capture || MoveOutcome.safe => l.pieceChoiceOutcome(colour, number, fromName, toName, outcome.name),
    MoveOutcome.home || MoveOutcome.out || MoveOutcome.plain => l.pieceChoice(colour, number, fromName, toName),
  };
}

/// Keys board.label, board.seat, board.seatYou, board.piece and seat.quit: what TalkBack reads for the board, one line per seat, the player's own first, then clockwise.
String boardSummary(AppLocalizations l, GameState state, int viewSeat) {
  final lines = [l.boardLabel];
  for (var step = 0; step < state.seats.length; step++) {
    final seat = (viewSeat + step) % state.seats.length;
    final colour = colourName(l, seat);
    final value = state.seats[seat];
    if (value.status == SeatStatus.quit) {
      lines.add(l.seatQuit(colour));
      continue;
    }
    final pieces = [for (var token = 0; token < value.tokens.length; token++) l.boardPiece(token + 1, placeName(l, value.tokens[token]))]
        .join(', ');
    lines.add(seat == viewSeat ? l.boardSeatYou(colour, pieces) : l.boardSeat(colour, pieces));
  }
  return lines.join('\n');
}

/// Keys seat.you and seat.computer: who plays [seat], seen from [viewSeat]. Another human shows by colour until online nicknames exist.
String playerName(AppLocalizations l, GameState state, int seat, int viewSeat) {
  if (seat == viewSeat) return l.seatYou;
  if (state.seats[seat].kind == SeatKind.bot) return l.seatComputer;
  return colourName(l, seat);
}
