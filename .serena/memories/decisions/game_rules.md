# Game rules (common Ludo, no variations except Indian star safe squares)
- One rule set for online, offline and bot games. Spec: docs/product/rules.md.
- Six needed to leave the yard; token enters on its start square.
- A six always gives another roll, also with no legal move and when it takes a token home; third six in a row cannot move and the turn passes.
- Capture a single opponent token: it returns to its yard. No extra roll for capture.
- Safe: start squares, star squares (one star 8 squares past each start), home columns. Colours may share safe squares. Nobody is sent back on a safe square, not even by a block.
- Two+ same-colour tokens form a block; an opponent landing on it off a safe square goes back to its yard; passing over a block is allowed.
- Exact number needed to reach home; reaching home gives no extra roll of its own.
- No legal move after 1–5: turn passes. Single legal move still needs a tap; no automatic moves.
- First player with all four tokens home wins; play continues until every place is settled.
