# Delivery board

Work top to bottom. Start a task only when everything in its Depends column is done. Update its status in the same change that does the work. Status values: todo, doing, blocked, done. Test IDs refer to [acceptance cases](../testing/acceptance.md).

## M1 · Monorepo foundation

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M1-01 | Root pnpm workspace, turbo.json, root build, test and lint scripts | – | – | done |
| M1-02 | apps/server: Fastify TypeScript skeleton with health route and test runner | M1-01 | – | done |
| M1-03 | apps/mobile: Flutter Android skeleton with a package.json wrapper for Turborepo tasks | M1-01 | – | done |
| M1-04 | packages/rules: fixture JSON format and rules version | M1-01 | – | done |
| M1-05 | Local PostgreSQL in Docker Compose, configured by environment | M1-02 | – | done |
| M1-06 | GitHub Actions running Turborepo test and lint | M1-02, M1-03 | – | done |
| M1-07 | Add real build, test and lint commands to CLAUDE.md | M1-02, M1-03, M1-04 | – | done |

## M2 · Rules engine

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M2-01 | Fixtures for play rules R1–R9 | M1-04 | GR1–GR9, T6 | done |
| M2-02 | Fixtures for quitting rules Q1–Q6 | M1-04 | QT1–QT4 | done |
| M2-03 | TypeScript engine in apps/server passing all fixtures | M2-01, M2-02, M1-02 | G4 | done |
| M2-04 | Dart engine in apps/mobile passing all fixtures | M2-01, M2-02, M1-03 | G4 | done |
| M2-05 | Bot move choice in both engines, fixtures with recorded dice | M2-03, M2-04 | G3 | done |

## M3 · Offline play

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M3-01 | Board rendering with colour plus shape per home | M2-04 | U1 | done |
| M3-02 | Action region: Roll button and piece choice tray | M3-01 | U1 | done |
| M3-03 | Local 20 s and 40 s windows on an elapsed-time clock, no pause | M2-04 | T1, T2, T3 | done |
| M3-04 | Offline match, one human and three bots with a varying thinking pause, start to finish | M3-02, M3-03, M2-05 | G2, G3 | done |
| M3-05 | Localization setup with the English string table | M3-01 | U2 | done |
| M3-06 | TalkBack labels, large text and reduced motion | M3-02 | U1, U2 | done |
| M3-07 | Piece hop animation square by square, off with reduced motion, and larger board tap areas | M3-02 | U4, U5 | done |
| M3-09 | Match frame: indigo cloth theme, bundled Anek Latin, turn bar with a fixed timer cell, board card, board turned to the player's seat, outcome words on piece buttons | M3-02, M3-03 | U1, U2, U7, U8 | done |
| M3-08 | Seat panels above and below the board, the seat to move as white card; each holds its seat's die: brief rolling animation, then the accepted number in dots, off with reduced motion | M3-09 | U6 | done |
| M3-10 | Destination outline for each ringed piece on the square it would land on | M3-09 | U9 | todo |
| M3-11 | Home screen with two play modes and results screen with places, on the cloth | M3-04 | U2 | todo |

## M4 · Server core

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M4-01 | Schema and migrations: match row and action receipts | M1-05 | N3 | todo |
| M4-02 | Roll and Move endpoints with action IDs and revision check | M4-01, M2-03 | T5, N1, N3 | todo |
| M4-03 | Deadlines and expiry through the same transition path | M4-02 | T1, T2, T3, T4 | todo |
| M4-04 | Restart recovery with a fresh window after outage | M4-03 | T7, N7 | todo |
| M4-05 | Retryable errors when the store is unavailable | M4-02 | N6 | todo |
| M4-06 | Server bots acting through the same path with a varying thinking pause | M4-03, M2-05 | G1, G3 | todo |

## M5 · Rooms and joining

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M5-01 | Guest account with device credential | M4-01 | I1 | todo |
| M5-02 | Create and join room, six-digit code, guess limits, last-seat race | M5-01 | J1, J4 | todo |
| M5-03 | Lobby with nickname on every join and bots filling empty seats | M5-02, M3-01 | I3, G1 | todo |
| M5-04 | QR share and scan with code fallback | M5-02 | J3 | todo |

## M6 · Online play

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M6-01 | WebSocket push of committed snapshots per open game screen | M4-02 | N2 | todo |
| M6-02 | Client reconnect, gap detection and foreground refresh | M6-01 | N1, N2 | todo |
| M6-03 | Missed-chance count, Leave confirmation and quitter handling | M4-03 | QT1–QT4, N5 | todo |
| M6-04 | Game continues without its creator. Ends when every human finished or quit. | M6-03 | N4, N5 | todo |
| M6-05 | Online match with three humans and one bot, start to finish | M6-02, M6-04, M4-06, M5-03, M3-08 | G1, U6 | todo |

## M7 · Data lifecycle

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M7-01 | 24 h cleanup of ended and idle games | M4-01 | PV2 | todo |
| M7-02 | Log redaction for tokens, credentials, links and nicknames | M4-02 | PV1 | todo |

## M8 · Turn notifications

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M8-01 | Firebase project and app configuration | – | – | blocked |
| M8-02 | Notification permission prompt and token stored on seat | M8-01, M5-03 | NT2 | todo |
| M8-03 | Send on roll window for backgrounded seats | M8-02, M6-01 | NT1, NT3 | todo |

## M9 · Ads

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M9-01 | AdMob account and test ad units | – | – | blocked |
| M9-02 | Banner on lobby and results with reserved region | M9-01, M5-03 | A1, A2, A3, A4 | todo |
| M9-03 | Pre-release policy review and Play target audience declaration | M9-02 | – | todo |
| M9-04 | Age-restricted ad treatment from the review | M9-03 | – | todo |

## M10 · Play Games link

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M10-01 | Optional link through a server-verified auth code | M5-01 | I2 | blocked |

## M11 · Deployment

The server runs locally until every feature milestone above is done.

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M11-01 | Deploy server and PostgreSQL to the VPS with Docker | M6-05, M7-02, M8-03, M9-02, M10-01 | – | blocked |
| M11-02 | Single PostgreSQL backup after each cleanup on the VPS | M11-01 | PV3 | todo |
| M11-03 | HTTPS invitation link, Android App Links and fallback page on the domain | M11-01 | J2 | blocked |

## M12 · Performance and release

| ID | Task | Depends | Tests | Status |
|---|---|---|---|---|
| M12-01 | Choose the entry-level test phone | – | – | blocked |
| M12-02 | Baseline measurements per the measurement plan | M12-01, M6-05 | U3 | todo |
| M12-03 | Scope review, store listing and release build | M12-02, M9-04, M11-02, M11-03 | S1 | todo |

## Waiting on the owner

| Task | Needed |
|---|---|
| M8-01 | Firebase project |
| M9-01 | AdMob account |
| M10-01 | Play Console app with Play Games Services |
| M11-01 | VPS access and backup location |
| M11-03 | Domain for invitation links |
| M12-01 | Entry-level phone model ([open question](../product/open.md)) |
