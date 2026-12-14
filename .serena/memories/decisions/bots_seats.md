# Seats and bots
- Every game has four seats. Online: 2-4 humans, bots fill empty seats before start. Offline: one human and three bots.
- Dice are random and fair for every seat; bots never see future dice. A bot decides from the current die and the public board only.
- Bots must feel like a real careful person, not a machine. Choice rules B1-B7 in docs/product/rules.md; scoring in packages/rules/README.md.
- Bot priorities: never walk into an opponent block unless forced; strongly prefer capture; then taking a token home; then leaving the yard on a six; avoid leaving tokens 1-6 squares ahead of an opponent, more so for advanced tokens; otherwise advance the leading token.
- Bot usually plays its best move, sometimes (15%) another move within 8 points; never one that skips a best capture. Random choice between equally good moves.
- Thinking pause varies like a person: short for an obvious move, longer for a close choice, always well inside the window. Lengths provisional.
- One bot level in v1.x.
