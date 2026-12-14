# Seats and bots
- Every game has four seats. Online: 2-4 humans, bots fill empty seats before start. Offline: one human and three bots, or pass-and-play 2-4 humans on one phone with bots in empty seats. Pass-and-play seats: two players red and yellow (opposite), three red, green, yellow, four all; red first. Board stays fixed with the first player's home bottom-left; turn bar names humans by colour ("Yellow's turn to roll") and bots "Green computer"; Leave asks which colour leaves.
- Dice are random and fair for every seat; bots never see future dice. A bot decides from the current die and the public board only.
- Bots must feel like a real careful person, not a machine. Choice rules B1-B7 in docs/product/rules.md; scoring in packages/rules/README.md.
- Bot priorities: never walk into an opponent block unless forced; strongly prefer capture; then taking a token home; then leaving the yard on a six; avoid leaving tokens 1-6 squares ahead of an opponent, more so for advanced tokens; otherwise advance the leading token.
- Bot usually plays its best move, sometimes (15%) another move within 8 points; never one that skips a best capture. Random choice between equally good moves.
- Thinking pause varies like a person, always well inside the window. Provisional: 0.7-1.5 s before a roll; before a move 0.5-0.9 s with one possible move, 0.9-1.6 s when one move is clearly best, 1.6-3.0 s when another move is within 8 points.
- Offline: bots and windows play out on match time, so a match left alone carries on as if watched.
- One bot level in v1.x.
