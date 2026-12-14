// What a legal move does, shown on its piece button (docs/design/system.md, piece choices). Worked out by applying the move to a copy, so it always agrees with the rules engine.

import '../rules/engine.dart';

enum MoveOutcome {
  /// Lands on an opponent block off a safe square and goes back to its own yard.
  sentBack,

  /// Sends a single opponent piece back to its yard.
  capture,

  /// Reaches home.
  home,

  /// Leaves the yard onto its start square.
  out,

  /// Lands on a start square, a star square or its home column.
  safe,

  /// None of the above.
  plain,
}

/// Outcome of the seat to move moving [token] by the current die. The move must be legal.
MoveOutcome moveOutcome(GameState state, int token) {
  final seat = state.turn;
  final before = state.seats;
  final result = apply(state, MoveCommand(seat, token));
  if (result is! Accepted) throw ArgumentError.value(token, 'token', 'not a legal move');
  final after = result.state.seats;
  final to = after[seat].tokens[token];
  if (to == Board.yard) return MoveOutcome.sentBack;
  for (var other = 0; other < before.length; other++) {
    if (other == seat) continue;
    for (var t = 0; t < before[other].tokens.length; t++) {
      if (before[other].tokens[t] != Board.yard && after[other].tokens[t] == Board.yard) return MoveOutcome.capture;
    }
  }
  if (to == Board.home) return MoveOutcome.home;
  if (before[seat].tokens[token] == Board.yard) return MoveOutcome.out;
  final square = boardSquare(seat, to);
  if (square == null || isSafeSquare(square)) return MoveOutcome.safe;
  return MoveOutcome.plain;
}
