# Acceptance catalogue · planned tests

These are future tests, not executed app results.

| ID | Exercise | Expected result |
|---|---|---|
| G1 | Three invited humans plus one computer | Four valid seats. Bot uses the same legal actions and deadlines. |
| G2 | Cold launch without networking | A computer match can start and finish without login or ads. |
| G3 | Bot turn with a recorded die sequence | Bot chooses from the current die and public board only. No access to future dice. Never walks into a block unless forced, never skips a best capture, and mostly plays its best move with occasional reasonable alternatives. |
| G4 | Run the shared rule fixtures in Dart and on the server | Identical legal actions and resulting states for the same rules version. |
| G5 | Pass-and-play on one phone with network off, with two, three and four players | Home asks how many players. Two players are red and yellow, three red, green and yellow; bots fill the empty seats. Only the seat to move can roll or move. The board stays fixed with the first player's home bottom-left. Turn bar, seat panels, TalkBack and results name each human by colour and each bot Computer (“Green computer” where the colour is not otherwise shown); no seat is “You”, and results show each human as Player under its colour. Every human hears the timer reminder in their own window. The game ends once every human has finished or quit (Q6). |
| G6 | Kill the app during an offline game, then reopen it | Home shows no Resume game. Nothing about the game was stored. |
| I1 | Platform sign-in cancelled or unavailable | Guest nickname path remains playable. |
| I2 | Existing guest game and conflicting platform profile | No silent seat replacement or account merge. |
| I3 | Join two rooms in a row | Nickname asked each time. No Play Games prompt before the player chooses to link. |
| J1 | Code 003421, expired code and concurrent last-seat joins | Leading zeros preserved, expiry enforced, at most one seat allocated. |
| J2 | WhatsApp invite with app installed or missing | Correct room preview or usable code fallback. |
| J3 | Scan QR or deny camera | Same destination, manual code always available. |
| J4 | Repeated wrong codes from one client | Guessing is limited and responses do not reveal which rooms exist. |
| T1 | No roll for 20 s | One missed turn, no move phase. |
| T2 | Roll at 4 s or 18 s | Move deadline at 44 s or 58 s respectively. |
| T3 | No move for 40 s after accepted roll | No piece moves. Expire once. |
| T4 | Attempt just before, at and after deadline | One deterministic outcome under approved boundary rule. |
| T5 | Duplicate roll, illegal move, old timeout | No second die, extension or double advance. |
| T6 | Roll six; roll 1–5 with no legal action; one legal action | Extra roll; turn passes; tap still required. |
| T7 | Server down across a roll deadline, then recovers | Fresh full window. No timeout and no missed chance recorded. |
| GR1 | Rolls of 1–5 and then 6 with all tokens in the yard | Only the 6 brings a token out, onto its start square, and gives another roll. |
| GR2 | Three sixes in a row | Third six cannot be moved. Turn passes. |
| GR3 | Land on a single opponent token off a safe square | Token returns to its yard. No extra roll. |
| GR4 | Land on an opponent token or block on a start square or on a star square eight past a start | No capture and nobody sent back. Both share the square. |
| GR5 | Land on an opponent block; pass over a block | Mover returns to its yard; passing is allowed. |
| GR6 | Token three squares from home rolls 5, then 3 | 5 is not legal for that token; 3 reaches home with no extra roll. A six that takes a token home still gives another roll. |
| GR7 | No legal move after a roll of 1–5; no legal move after a six | Turn passes without a move window; after the six the same player rolls again. |
| GR8 | Move window missed after a six | Turn ends. Extra roll lost. |
| GR9 | First player gets all tokens home; every human finishes while bots still play | Winner declared. Play continues for remaining places. Once every human has finished or quit the game ends and seats still playing are placed by token progress. |
| QT1 | Five missed windows in a row; four then an accepted roll | Quitter after five; count resets after the roll. |
| QT2 | Leave, then cancel; Leave, then confirm; Leave on a shared phone | Cancel keeps the seat. Confirm quits at once. On a shared phone Leave first asks which colour leaves and quits only that seat. |
| QT3 | Quitter during a game | Tokens removed, turns skipped, last place. No bot takes the seat. |
| QT4 | Disconnect for under five windows, then reconnect | Same seat, count as missed windows only. No quit. |
| N1 | Simulate latency, dropped acknowledgements and duplicate packets | Same action ID yields one committed effect. |
| N2 | Switch networks, kill app and reopen | Same seat and canonical phase, no fresh timer. |
| N3 | Crash before commit and after commit before reply | No phantom move or second committed roll. |
| N4 | Creator disconnects and later returns | Others can continue. No host dependency or implicit bot. |
| N5 | All humans absent | Each absent human quits after five missed chances. The game then ends (Q6). Any unfinished remainder is deleted after 24 h without human activity. |
| N6 | Store unavailable during a roll or move | Retryable error, no acknowledgement of uncommitted state, client shows reconnecting. |
| N7 | Restart with overdue roll and move deadlines | Each overdue phase gets one fresh full window. |
| U1 | Compact phone with overlapping pieces and TalkBack | Every legal choice identifiable and reachable without colour alone. |
| U2 | Large text, long pseudo-translations and reduced motion | No clipped critical action or mandatory animation. |
| U3 | Repeated match, reconnect and exit cycles | Measure retained memory and idle work. Investigate sustained growth. |
| U4 | Compact phone: tap beside a ringed piece, and on a square holding two ringed pieces | A tap near a ringed piece moves it, including a piece still in its yard. A tap that could mean two pieces moves neither and the player can still pick either. A tap never moves a piece that is not ringed. |
| U5 | Move a piece six squares, into the home column and home, with and without reduced motion | The piece hops square by square along its own path, briefly. With reduced motion it appears on its new square at once. The hop never shortens a turn window or blocks the next action. |
| U6 | Any seat rolls, offline and online: the player, a bot, another phone, and the same number twice in a row | Every phone shows that seat's die beside its home leaping, spinning and flicking through other faces, then landing on the number in dots with a bounce. Online the die lands only on the number the server accepted. With reduced motion the number appears at once. The roll never delays the move window or the next action. Tapping your own die rolls when Roll is offered; other dice do nothing. |
| U7 | Open a match as each seat, offline and online, and a pass-and-play match | Every phone draws its own home bottom-left with seats in clockwise order; a pass-and-play match draws its first player's home there and never turns. Positions, rules, labels and messages match an unturned board. |
| U8 | Legal choices that leave the yard, capture, land on a block, reach home, land on a safe square, or none of these, with TalkBack | Each piece button shows the matching word (Out, Capture, Sent back, Home, Safe, Move) and its label adds the outcome when the places alone do not say it. The word always agrees with the move the rules engine makes. |
| U9 | Compact phone, it is the player's move with up to four ringed pieces, with and without reduced motion | Every piece is the same pawn shape in its seat's colour. A dashed ring in the player's colour turns round each ringed piece, still with reduced motion, and stops once a piece moves, leaving no running animation. Each ringed piece shows a faint pawn outline with its number on the square it would land on. Outlines never cover a ringed piece or catch a tap, and vanish once a piece moves. |
| A1 | Banner loads late, rotates or fails | No overlapping or moving active controls. |
| A2 | Short screen, offline or consent unavailable | Suppress unsuitable ads without blocking play. |
| A3 | Inspect every ad-enabled screen | Safe separation from repeated gestures, no misleading controls. |
| A4 | Inspect a live match, the lobby and results | Banners appear on lobby and results only. None in a live match. |
| S1 | Review scope and navigation | No leaderboard or ranking integration. |
| PV1 | Inspect server and client logs after join, link and reconnect | No raw tokens, resume credentials, invitation URLs or nicknames. |
| PV2 | Run cleanup with rooms ended 23 h and 25 h ago, an unfinished match whose last human activity was 25 h ago with bot turns and timeouts since, and one with a human move 1 h ago | The 25 h ended room and the 25 h idle match are deleted with receipts and resume grants. The other two are untouched. |
| NT1 | Player backgrounds the app, then their roll window opens | One notification. Tapping opens the room with the stored deadline. |
| NT2 | Notification permission denied or token missing | Play continues. No repeated prompt in that room. No deadline change. |
| NT3 | Offline game, bot seat, or player with an open socket | No notification. Token deleted when the match is deleted. |
| PV3 | Take a backup after a cleanup | Only one backup exists. It contains no deleted game. |

## Measurement plan

Use a physical entry-level Android device and a mid-range comparison device. Record model, RAM, OS, screen size, build mode, tool version and test seed. Report sample counts and distributions. Set budgets only after baseline and device selection. No budget exists yet.

| Metric | Method | Conditions |
|---|---|---|
| Cold start to interactive home | Release build, repeated launches | Offline and online |
| Frame build and raster times | Profile mode, DevTools performance view | Board animation, piece choice, banner load on lobby |
| Dart heap, native memory and RSS | Profile mode, DevTools memory view | Idle, active match, after repeated exit cycles (U3) |
| Download and install size | `flutter build appbundle --analyze-size`, then Play Console size | With and without a test ad SDK |
| Bytes per turn and reconnect time | Server and client counters on a test build | Normal, high latency and packet loss |
| Idle CPU and wake-ups | Android profiler during waiting turns | Screen on, other player's turn |

For rule parity share fixtures with initial state, rules version, supplied die, command, expected legal actions and resulting state. Inject dice only in tests. Include stale actions and invalid moves. Compare Dart and server outputs using stable logical positions. A bot must never inspect future dice. Format and tradeoffs are in [investigations](../research/investigations.md#1-shared-rule-fixtures-without-a-shared-runtime).
