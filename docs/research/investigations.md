# Engineering investigations · 14 December 2026

Evidence and recommended directions for setup questions. Nothing here is approved. Decisions stay in the [decision log](../architecture/decisions.md). Sources and access dates are in [primary references](sources.md).

## 1. Shared rule fixtures without a shared runtime

**Answer: yes.** Fixtures are data, not code. A Dart test runner and a TypeScript test runner read the same JSON files and compare results.

- Each fixture holds rules version, initial state, injected die, command, expected legal actions in a defined order, and expected resulting state or rejection reason.
- Use integers and strings only. Positions are logical track indices, never screen coordinates. No floats, timestamps or random seeds inside rule fixtures.
- Sort keys and list legal actions in a canonical order so both runners compare by value.
- A fixture set changes only with a rules version bump. Both runners must pass the same version before release.
- Timing stays outside the pure rules. Deadline cases belong to service and client tests.

| Option | Benefit | Cost |
|---|---|---|
| Two engines with shared fixtures · recommended | No runtime coupling. Each side stays idiomatic. | Two implementations. Parity depends on fixture coverage. |
| Dart engine compiled to JavaScript or WebAssembly for the server | One implementation | Build coupling into Fastify, debugging across toolchains, unmeasured size and start-up cost |
| Server in Dart | One language | Contradicts confirmed Fastify (P1) |

Fixtures live in `packages/rules` (D21). The server is TypeScript (D05).

## 2. Smallest persistence that recovers a committed roll

**Recommended: one canonical match row plus action receipts, written in one transaction.**

- Match row: match ID, rules version, revision, phase, current die, deadline, seats and pieces as one serialized state.
- Receipt row: match, actor, action ID, request fingerprint, result and resulting revision.
- Roll: generate the die, write state at revision + 1 and the receipt in one transaction guarded by the expected revision, then reply.

| Crash point | Store contents | Retry outcome |
|---|---|---|
| Before commit | Old revision, no receipt | Same action ID produces one new roll. No player saw the earlier value. |
| After commit, before reply | New revision and receipt | Recorded die returned. No second roll. |

A snapshot history table, event log or cache is unnecessary for this guarantee. Receipts are deleted with their match 24 h after it ends (D12).

## 3. Transport and store for sparse turn traffic

Traffic per match is a few actions per turn and small snapshots. There is no existing runtime in the repository, so no incumbent choice.

| Transport | Fit | Concern |
|---|---|---|
| HTTPS commands plus WebSocket push of versioned snapshots · recommended direction | Commands retry with action IDs. Push only signals new revisions. Gap or socket loss means fetch a snapshot. `dart:io` has a WebSocket client. `@fastify/websocket` builds on `ws`. | Two paths to secure and test |
| Single WebSocket for commands and push | One connection | Command retries and acknowledgements must be rebuilt on the socket |
| Socket.IO | Built-in reconnection | Extra protocol and client package. Its recovery and delivery limits were not rechecked in this pass. The design must not depend on them. |
| Polling only | Simplest server | Rejected by the owner. Delayed turn visibility, battery and data cost. |

| Store | Fit | Concern |
|---|---|---|
| SQLite in WAL mode on one server | Smallest operational footprint. Transactions suit the receipt model. One writer at a time is ample for sparse turns. | Same host only. Backups and restore are our job. Scaling past one instance requires migration. |
| PostgreSQL | Managed backups, multiple instances later | A new service and cost |

Owner decision: PostgreSQL in Docker on the owner's VPS (D05). Redis only after a measured need. No constant polling.

Owner confirmed transport (D05):

- While a room screen is open, the phone holds one WebSocket. The server pushes the new snapshot after every committed transition, including timeouts and bot turns. Nothing else flows while nobody acts.
- Roll, Move and Join go over HTTPS with action IDs. Retries and duplicate handling stay simple.
- WebSocket ping frames keep the connection alive through mobile networks. Set the interval after measuring. These are control frames, not state requests.
- The phone fetches a snapshot once only after connecting, after a revision gap or after returning to the foreground.
- In the background the socket closes. The server sends a Firebase Cloud Messaging turn notification instead (D15).
- One Fastify process on the VPS holds the sockets. Redis pub/sub is needed only if a second process is added.

Measure bytes per turn and reconnect time on the test build.

## 4. Android platform identity beside anonymous play

Play Games Services guidance says it must not be the game's primary identity. It recommends a guest account that can later be bound to the Play Games player.

- Owner decision (D19): guest first. First launch creates an opaque player ID and a device-held credential. The nickname is entered on every join and stored on the seat.
- Play Games sign-in is automatic at launch in PGS v2 and may fail silently. Guest play never waits for it.
- To link, the client requests a server auth code. The server exchanges it and verifies the player with Google. Never store a client-reported player ID.
- Linking is explicit and never replaces an active seat. Conflicts stop and ask.
- The Recall API is the documented alternative for restoring a game account without our own sign-in system. It needs separate review.

Linking is optional and user-initiated. It restores the guest account on another device. Conflicts stop and ask. Flutter plugin support for server auth codes is unverified.

## 5. Tapping every legal choice on a compact display

**Answer: yes, through a choice tray. Not by board cells alone.**

- A turn has at most four legal pieces. Four 48 dp buttons plus three 8 dp gaps need 216 dp, which fits a 320 dp width with 16 dp margins (288 dp).
- Board cells are 15 across. A full-width board gives 24 dp cells at 360 dp and about 21 dp at 320 dp. Cells cannot meet 48 dp, so board taps are a convenience, never the only path.
- Vertical arithmetic for a 360 × 640 dp screen without a match banner: turn bar 40, two rows of seat panels at 48 each, board 360 including its card edge, action region 72. Total 568 dp, the screen less a 24 dp status bar and a 48 dp navigation bar; the board shrinks first on shorter screens. Large text needs testing (U1, U2).
- A large anchored adaptive banner can be 50–150 dp, up to 20% of screen height. The owner kept banners off the live match (D11, A4).

Unresolved: minimum supported screen and tray behaviour when several pieces share a cell.
