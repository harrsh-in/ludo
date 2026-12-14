# Game rules (common Ludo, no variations except Indian star safe squares)
- One rule set for online, offline and bot games. Spec: docs/product/rules.md.
- Six needed to leave the yard; token enters on its start square.
- A six gives another roll; third six in a row cannot move and the turn passes.
- Capture a single opponent token: it returns to its yard. No extra roll for capture.
- Safe: start squares, star squares, home columns. Colours may share safe squares.
- Two+ same-colour tokens form a block; an opponent landing on it goes back to its yard; passing over a block is allowed.
- Exact number needed to reach home; no extra roll for reaching home.
- No legal move: turn passes. Single legal move still needs a tap; no automatic moves.
- First player with all four tokens home wins; play continues until every place is settled.
