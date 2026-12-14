# Decision log

| ID | Status | Decision or question | Why it matters |
|---|---|---|---|
| D01 | Owner confirmed | Flutter Android first, iOS later. Fastify online service. | Isolate Android-only services behind platform boundaries. |
| D02 | Owner confirmed | Claude tooling and documentation only in this pass. | No runtime dependencies or scaffold. |
| D03 | Proposed | One server owns online transitions. A Dart engine handles offline play. | Requires shared conformance fixtures to avoid drift. |
| D04 | Proposed | Conventional Indian board with restrained chrome. | Familiar geometry with modern controls. |
| D05 | Owner confirmed in part | PostgreSQL in Docker on the owner's VPS. Redis only after a measured need. No constant polling. HTTPS actions plus one WebSocket per open game screen for pushed snapshots. Server in TypeScript. | PostgreSQL holds authoritative state and receipts. |
| D06 | Superseded by D19 | Play Games identity linking. Ad placement is settled by D11. | See D19. |
| D07 | Adopted · setup | Checker discovers docs, rules and skills, verifies referenced paths and maps each P requirement to existing tests. Fixture test in .claude/hooks/test-check.cjs. | Keeps a second run repeatable. |
| D08 | Adopted · setup | Official skill-creator plugin enabled at project scope. | Tooling only. See [tooling](../research/tooling.md). |
| D09 | Proposed | Dart and server engines share versioned JSON rule fixtures. No shared runtime. | Parity without coupling Fastify to Dart. |
| D10 | Proposed | Canonical match row plus action receipts in one transaction. | Smallest model that recovers a committed roll. |
| D11 | Owner confirmed | Banners on lobby and results screens only. No banner on the live match screen. | Follows AdMob placement guidance. Reduces ad inventory. |
| D12 | Owner confirmed | Cleanup every 24 h deletes games that ended or expired more than 24 h ago, and unfinished games with no human activity for 24 h. 12 h or 6 h also acceptable. No match history. One database backup, replaced by each new backup. | Bounds stored player data. |
| D13 | Owner confirmed | Declare the Play target audience after a pre-release policy review. Plan for AdMob teen age treatment. | Affects ad SDK configuration and store review. |
| D14 | Owner confirmed · tooling | Serena memories under decisions/ hold current business decisions per domain. Claude auto memory is off for this project. | One memory source. Docs keep specifications and evidence. |
| D15 | Owner confirmed | Firebase Cloud Messaging turn notifications for backgrounded online players. | New external service. Requires a Firebase project before implementation. |
| D16 | Owner confirmed | Common Ludo rules with Indian star safe squares. No variations such as capture bonus. One rule set everywhere. | Fixtures and bots follow [rules](../product/rules.md). |
| D17 | Owner confirmed | Five missed chances in a row or a confirmed Leave make a permanent quitter. Tokens removed, turns skipped, last place. | Replaces an open abandonment question. No bot takeover. |
| D18 | Owner confirmed | Four seats. Online 2–4 humans plus bots. Offline one human and three bots. Bots play to win with random tie-breaks. One level. | Defines the seat matrix for tests. |
| D19 | Owner confirmed | Guest account first. Nickname on every join. Google Play Games link is optional and user-initiated. | Nicknames live on seats and are deleted with the match. |
| D20 | Adopted under owner delegation | Acceptance strictly before the deadline. After an outage each pending phase gets a fresh full window, with no timeout or missed chance. Offline play never pauses. | Owner delegated remaining choices on 14 December 2026. |
| D21 | Owner confirmed | One repository with Turborepo and pnpm: `apps/mobile` (Flutter), `apps/server` (Fastify, TypeScript), `packages/rules` (shared JSON rule fixtures). | Folder names follow Turborepo convention. The Flutter app needs a small package.json wrapper so Turborepo can run its tasks. |
| D22 | Owner confirmed | The server runs locally until every feature milestone is done. VPS deployment, backups and the invitation domain come just before release. | Invitation links (J2) cannot be verified before deployment; joining uses codes and QR until then. |
| D23 | Owner confirmed | App name "Ludo". Android application ID `com.harrsh.ludo`. | The ID is permanent after the first Play release; Firebase and Play Games register against it. |
| D24 | Owner confirmed | Common board: one star square eight squares past each start, eight safe squares in all. A safe square protects every token, so a block there sends nobody back. | Fixes R4 and R5 for fixtures; affects GR4 and GR5. |
| D25 | Owner confirmed · process | Claude's scope is the whole project. Any bug or stale text found while working is fixed immediately, in any file, and reported. | Board tasks still run one at a time; owner-only decisions still need the owner. |
| D26 | Owner confirmed | Basic Ludo: a six always gives another roll, also with no legal move and when it takes a token home; only the third six in a row passes the turn. When the game ends with seats still playing, they are placed after the finishers by total token progress, ties to the lower seat. | Settles R2 against R7 and the ranking for Q6; affects T6, GR6, GR7, GR9. |
| D27 | Owner delegated | Bots weigh moves like a careful person (B1–B7): no walking into a block unless forced, capture, home, leave the yard, stay out of reach, advance the leader. Usually the best move, sometimes a near-best one. Thinking pause varies. Gameplay details the docs leave open are Claude's call under basic Ludo. | Makes bots feel human and lets work proceed without asking on gameplay details. |
| D28 | Owner confirmed | Tapping a ringed piece on the board moves it by the die, or out of its yard on a six, as in common Ludo apps. Tap areas reach beyond the drawn piece. A moved piece hops square by square, off with reduced motion. Piece buttons under the board stay. | Board taps are the main way to move; the buttons remain the accessible path. Affects U4, U5. |
| D29 | Owner confirmed | Each seat has a die beside its home. Every roll, by the player, a bot or another phone, tumbles briefly and lands on the accepted number in dots, seen by everyone in the game. Off with reduced motion. | Online the die lands only on the server-accepted number. Affects U6. |

## Entries · 14 December 2026

**D07.** Owner: engineering. Context: the starter check listed files by hand, so new docs and skills went unchecked. Alternatives: keep the manual list, or adopt a third-party linter (rejected: new dependency). Evidence: fixture run of `node .claude/hooks/test-check.cjs`. Consequence: renaming a P requirement's test ID fails the check. Reversal: restore the earlier script. Affects: none at runtime.

**D08.** Owner: engineering. Context: [tooling](../research/tooling.md) named skill-creator as the candidate for refining project skills. Alternatives: skip, or rely on built-in plugin evaluation only. Evidence: file review in tooling. Consequence: each clone must run the install command once. Reversal: uninstall at project scope. Affects: none at runtime.

**D09, D10.** Owner: engineering, pending implementation request. Evidence and alternatives: [investigations](../research/investigations.md) sections 1 and 2. Reversal: cheap before code exists. Affects: G4, N3, T5.

**D15.** Owner: product, confirmed. Context: a backgrounded phone has no socket and could miss the 20 s roll window. Evidence: FCM delivery and Android notification permission in [sources](../research/sources.md). Consequence: a new Firebase project, a device token per seat, and a permission prompt on Android 13+. Notifications never change deadlines. Reversal: stop sending and drop tokens. Affects: NT1–NT3.

**D11.** Owner: product, confirmed. Evidence: AdMob banner guidance in [sources](../research/sources.md). Consequence: lower ad inventory, safer play. Reversal: layout change after ad review. Affects: A3, A4.

**D05, D12.** Owner: product, confirmed. Context: a single VPS with Docker. Consequence: one PostgreSQL instance with our own backups. A cleanup run every 24 h means a game can exist for just under 48 h after it ends. Human activity is a human roll, move, join or resume; timeouts and bot turns do not count, otherwise an all-absent game with a bot would never be deleted. A single backup has no fallback if it is corrupt. Reversal: moving hosts needs a data migration. Shortening the horizon is cheap. Affects: N3, N5, N6, N7, PV2, PV3.

**D16–D20.** Owner: product, 14 December 2026. Evidence: [Ludo on Wikipedia](https://en.wikipedia.org/wiki/Ludo), Rules section, for D16. The owner asked for common rules without innovations. Block passing and no extra roll for reaching home follow the article's silence and its variation list. D20 applies the recommendations the owner delegated. Reversal: rule changes need a rules version bump and new fixtures. Affects: GR1–GR9, QT1–QT4, T6, T7, N5, N7, I3.

**D26.** Owner: product, 14 December 2026. Context: R2 and R7 disagreed on a six with no legal move, R6 left a six that takes a token home open, and Q6 did not rank seats still playing when the game ends. The owner asked for basic Ludo rules everyone knows and chose ranking by progress. Alternatives: turn passes on a six without a move, unranked or played-out bot seats. Consequence: a six never ends a turn except the third in a row. Reversal: rules version bump and new fixtures. Affects: T6, GR6, GR7, GR9.

**D27.** Owner: product, 14 December 2026. Context: rules.md listed bot aims without an order. Asked for an order, the owner said to follow the basic Ludo everyone knows, decide such details without asking, and make the bot feel like a real person, not mechanical. Alternatives: a strict priority list, which is predictable; greedy play without safety, which is easy to beat. Consequence: integer scoring shared by both engines through bot fixtures, a 15% chance of a near-best move, and a varying thinking pause in M3-04 and M4-06. CLAUDE.md and the next-task skill now let Claude settle open gameplay details and record them. Reversal: change weights and fixtures, cheap before release, a rules version bump after. Affects: G1, G3.

**D28.** Owner: product, 14 December 2026. Context: the owner asked that pressing a piece moves it, as in Ludo games on the market, and confirmed adding a hop animation and larger tap areas. Alternatives: piece buttons only, which feel unlike other Ludo apps; instant moves, which hide what happened. Consequence: board task M3-07 with acceptance cases U4 and U5; the design doc treats board taps as the main way to move. Reversal: drop the animation or tap zones, cheap. Affects: U4, U5.

**D29.** Owner: product, 14 December 2026. Context: the owner asked for a dice rolling animation that everyone in the game sees, with the number on the die, and chose a die beside each home over one shared die. Alternatives: one shared die by the turn label, which saves space but hides who rolled; text only, which feels unlike a board game. Consequence: board task M3-08 with acceptance case U6; M6-05 also verifies U6 online. Reversal: swap to one shared die, cheap. Affects: U6.

For a consequential change, add a dated entry with status, owner, context, alternatives, evidence links, consequences, reversal cost and affected acceptance cases. Supersede earlier decisions explicitly. Do not record a technical preference as a user requirement.
