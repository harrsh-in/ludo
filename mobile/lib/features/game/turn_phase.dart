// Where a turn stands (docs/LUDO_RULES.md section 7). Resolving a landing and passing the turn take no time, so LudoMatch does both at once.
enum TurnPhase {
  waitingForRoll,
  rolling,
  checkingMoves,
  waitingForToken,
  moving,
  gameOver,
}
