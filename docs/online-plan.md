# Online multiplayer (v2): build plan

## Context

- The offline game is built. The user now wants private online games with friends.
- `api/` is an empty Fastify server, kept as the base for this.
- Result: people create a game, share a link or a 6 digit code, and play live. The offline game stays as it is.

## How to use this plan

- The user asked to build from this plan with no new plan. Do not enter plan mode. Do not design again.
- All rules of `CLAUDE.md`, `api/CLAUDE.md` and `mobile/CLAUDE.md` still hold, except "plan big tasks first".
- Build one phase at a time, in order. A phase is done when its "Done when" list and `bash scripts/check.sh` pass. Then report, and stop until the user says go on.
- A fact marked "check" is not confirmed. Look at the official docs or the installed package before using it.
- Something here does not fit the code: choose the smallest change that keeps the user decisions, and say so in the report. Ask only if a user decision would change.
- Never commit, push, deploy, or call the live server unless the user asks.

## Setup, once

1. The repository was on a detached HEAD at `67b9b0f`. Run `git status`. If still detached, create the branch `feat/online` there. Keep the uncommitted change in `.serena/memories/decisions.md`: it holds the user decisions below.
2. Copy this file to `docs/online-plan.md`, and work from that copy. Delete the copy at the end of phase 6.

## User decisions

- Guest play, and optional Google login. No email and password login.
- Google login keeps only the profile: same name and running game on a new phone.
- Join by link or 6 digit code, one code per game for everyone. No games with strangers.
- Bots fill empty seats and are marked as bots.
- 20 seconds to act. After that a bot plays that turn only. The next turn waits for the player again.
- The host can remove a player during a game. A bot then plays that seat to the end.
- Host away for 60 seconds: the next online player becomes host and stays host.
- Everyone away: the game pauses, and is deleted after 24 hours.
- No chat of any kind, emojis included.
- Play Store audience: 13 and above.

## Smaller choices

- The 20 seconds count for each tap needed (a roll, or a token pick). When they run out, the bot plays the rest of that turn, bonus rolls included.
- A game needs at least 2 people and has at most 4. Each picks a free color in the lobby, as no color is preset. Bots take the rest.
- The code works only in the lobby. It is removed when the game starts.
- One open game (lobby or playing) per person.
- Closing the screen keeps the seat. Home shows a card to return. "Leave for good" gives the seat to a bot, or frees it in the lobby.
- A removed player cannot join that game again.
- A seat that becomes a bot takes a free name of Kabir, Rohan, Kiara, Navya.
- "Play Again" (host only) brings the people who are online back to the lobby, with a new code.
- The last person leaves for good: the game is deleted.
- A profile unused for 12 months is deleted.

## Architecture

- **The server decides everything.** The phone sends only what was tapped. The server rolls, checks, saves, then sends.
- **HTTP** for profile, login, create and join. **WebSocket** for the lobby and the game.
- **One Node process.** Live matches are in memory. Each change of the state is saved in Postgres before it is sent.
- **Redis** is not used for matches: ours saves nothing to disk. Do not add pub/sub or a second process.
- **Same turn steps as the phone.** The server runs the state machine of `GameNotifier` and sends each step with its length. The phone puts it into its `Turn` and animates it.
- **Every message holds the full state** (it is small), so a missed message heals itself.
- **Rules exist twice:** Dart offline, TypeScript online. One file of test cases must pass in both.
- One word per thing: `match` in code, tables and addresses. "Game" in text for players.

## Contract

`docs/ONLINE.md` gets this section, the user decisions and the smaller choices. It is then the one source of truth.

### Every request

- Header `X-Ludo-Protocol: 1`. Lower than the server accepts: 426 `UPDATE_REQUIRED`. Not asked on `/live` and `/health`.
- Header `Authorization: Bearer <token>`, except on `POST /players`. On `POST /sessions/google` it is optional. Missing or wrong: 401 `SIGNED_OUT`.
- Errors are `{code, message}` through `AppError`.

### HTTP

| Request | Body | Answer | Errors |
| --- | --- | --- | --- |
| `POST /players` | `{name}` | 201 `{player, token}` | |
| `GET /players/me` | | `{player}` | |
| `PATCH /players/me` | `{name}` | `{player}` | |
| `DELETE /players/me` | | 204 | |
| `POST /sessions/google` | `{idToken, name}` | `{player, token}` | 401 `GOOGLE_REFUSED`, 409 `IN_A_MATCH` |
| `DELETE /sessions/current` | | 204 | |
| `POST /matches` | | 201 `{matchId}` | 409 `IN_A_MATCH` |
| `POST /matches/join` | `{code}` | `{matchId}` | 404 `CODE_NOT_FOUND`, 409 `MATCH_FULL`, 409 `IN_A_MATCH`, 403 `REMOVED` |
| `GET /matches/current` | | `{matchId}`, or `{matchId: null}` | |
| `GET /matches/:matchId/socket` | | WebSocket | 404 `MATCH_NOT_FOUND`, also for a person who is not in it |

- `player` is `{id, name, hasGoogle}`.
- `name`: trimmed, 1 to 14 characters, as `playerNameMaxLength` in `mobile/lib/core/player_name.dart`.
- `code`: exactly 6 digits, as text, as it can start with 0.
- A started or unknown code gives the same `CODE_NOT_FOUND`.

### Phone to server, on the socket

- Lobby: `{type: "pickColor", color}`, `{type: "start"}` (host).
- Game: `{type: "roll", version}`, `{type: "move", version, token}`.
- Both: `{type: "removePlayer", playerId}` (host), `{type: "leave"}`.
- After the end: `{type: "playAgain"}` (host).

### Server to phone, on the socket

- `{type: "lobby", code, hostId, people}`
- `{type: "turn", version, phase, match, after, token, die, waitMs, timeLeftMs, isBotPlaying, hostId, people}`
- `{type: "error", code, message}`
- `people`: `[{playerId, name, color, isOnline}]`. `color` is null until picked.
- `phase`: the names of `TurnPhase` in `mobile/lib/features/game/turn_phase.dart`.
- `match` and `after`: the saved form of `docs/LUDO_RULES.md` section 9. `after` is null unless a roll or move is under way.
- `waitMs`: what is left of this step, or null while it waits for a tap. `timeLeftMs`: what is left of the 20 seconds, or null.
- `isBotPlaying`: the 20 seconds ran out, and a bot plays this turn for the person.
- On connect, the server sends one `lobby` or `turn` message at once.

### Rules of the socket

- The seat comes from the login, never from the message.
- `version` goes up by 1 at every save. An action with another version, in a wrong phase, or from the wrong person is ignored, with no error. This covers double taps.
- A message that does not fit its zod schema: `error`, and nothing changes.
- Close codes: 1012 server restarts, 1008 too many messages, 4001 opened on another phone, 4002 removed by the host, 4003 left for good, 4004 signed out or profile deleted.
- The phone connects again after any other close, and after 1012. Never after 1008, 4001, 4002, 4003 and 4004.

### Limits

- `POST /players`, `POST /sessions/google`, `POST /matches`, `POST /matches/join`: 10 a minute for each address. All other requests: 60.
- Socket: message size at most 1024 bytes, at most 20 messages in 10 seconds.
- Ping every 30 seconds. No pong until the next ping: the server ends the socket.

### Tables

| Table | Columns |
| --- | --- |
| `players` | `id` uuid, `name`, `google_subject` (unique, null for a guest), `created_at` |
| `sessions` | `token_hash` (primary key), `player_id` (cascade), `created_at`, `last_used_at` |
| `matches` | `id` uuid, `code` (unique, null once started), `status` (`lobby`, `playing`, `finished`), `host_id`, `state` jsonb (null in the lobby), `version`, `last_active_at` |
| `match_players` | `match_id` + `player_id` (primary key, both cascade), `color` (null until picked), `joined_at`, `removed_at` |

- `color` is unique in a match among people who are not removed.

## Phase 1: rules on the server

**Files**

- `docs/ONLINE.md` (new): see Contract.
- `mobile/tool/engine_cases_test.dart` (new), run with `flutter test tool/engine_cases_test.dart` like `tool/store_images_test.dart`. It writes `docs/engine-cases.json` from `LudoMatch`:
  - `stepTimes`: `botRollWait`, `botMoveWait`, `personRollWait`, `rollTime`, `noMovesPause`, `threeSixesPause`, `autoMovePause`, `stepDuration` of `mobile/lib/core/layout.dart`, in milliseconds.
  - `cases`: `[{name, match, steps: [{die, outcome, legalMoves, token, after}]}]`. `token` null means `passTurn`. The cases are those of rules section 10, and 3 full random games. In the random games `after` is there only at every 25th step and the last one, to keep the file small.
- `mobile/test/engine_cases_test.dart` (new): replays the file with `LudoMatch`, and compares `stepTimes` with `layout.dart`.
- `api/src/engine/board.ts`: port of `mobile/lib/engine/board.dart` and `cellAt` of `seat_color.dart`.
- `api/src/engine/ludo-match.ts`: port of `ludo_match.dart` and `seat.dart`. Pure functions on the saved form: `startMatch`, `rollDie`, `moveToken`, `passTurn`, `legalMoves`, `outcomeOf`, `isOver`, and `giveSeatToBot(match, color, botName)`.
- `api/src/engine/turn.ts`: port of `_next`, `_choose`, `_awaitRoll`, `_roll`, `_move` of `mobile/lib/features/game/game_provider.dart`. Pure, no timers. "Is a bot" means `seat.type === 'BOT'` or `isBotPlaying`.
- `api/src/engine/step-times.ts`: the times above.
- `api/src/engine/secure-random.ts`: on `randomInt` of `node:crypto` (upper end not included): `rollDie`, `pickOne`, `delay`. `pickOne` shuffles first, as rules section 8 asks.
- Tests next to each file. `ludo-match.test.ts` replays `docs/engine-cases.json`.
- Text that says v2 is later: `CLAUDE.md`, `api/CLAUDE.md`, `mobile/CLAUDE.md` ("100% offline"), `docs/build-brief.md`, `.claude/skills/fastify-api/SKILL.md` as facts change, and the memories `core` and `server`.
- New shared helpers go into the table "Never build these by hand" of `api/CLAUDE.md`, in this and every later phase.

**Done when**

- The same `docs/engine-cases.json` passes in Dart and in TypeScript.
- Random full games end with places 1 to 4 on the server.

## Phase 2: players and matches over HTTP

**Files**

- `api/src/db/schemas/`: one file per table, exported from `index.ts`. Then the first migration.
  - Normal way: `pnpm run migration:generate`. It needs the Infisical project of Ludo, which may not exist yet. Drizzle needs no database to generate, so without it use a made-up local `DATABASE_URL` with `pnpm exec drizzle-kit generate`.
- `api/src/test/test-database.ts`: `createTestDatabase` applies the migrations (`drizzle-orm/pglite/migrator`).
- `api/src/plugins/protocol.ts`: checks `X-Ludo-Protocol`.
- `api/src/plugins/session.ts`: the guard. It reads the token, finds the session by its hash, and decorates the request with the player. It writes `last_used_at` at most once a day.
- `api/src/modules/players/players.routes.ts`, `players.service.ts`.
- `api/src/modules/sessions/sessions.routes.ts`, `sessions.service.ts`: token making, logout. Google comes in phase 5.
- `api/src/modules/matches/matches.routes.ts`, `matches.service.ts`: create, join, current.
- `api/src/modules/matches/live-match.ts`: one live match. Lobby part now: `join`, `pickColor`, `removePlayer`, `leave`. It has a queue, so one action runs at a time, and a list of listeners for changes.
- `api/src/modules/matches/live-matches.ts`: finds a live match, or loads it from Postgres once, even when two ask at the same time.
- `api/src/app.ts`: registers all of it.

**Rules**

- Every change of a match goes through its `LiveMatch`, also from HTTP.
- Token: 32 random bytes, base64url. Only its SHA-256 hash is stored. Token, name and code are never logged.
- Code: `randomInt(0, 1_000_000)` with leading zeros. If taken, try again.
- "One open game per person" is checked in a transaction that locks the player's row.
- `DELETE /players/me` leaves the open game for good first.
- Reuse `AppError`, `parseInput`, `perMinute`, `buildTestApp`.

**Done when**, by tests

- Create, join and leave work. The 5th person gets `MATCH_FULL`.
- Wrong code, started game, removed player, second open game, old protocol, no token, deleted profile: each gives its error.
- Two people joining for the last seat at the same time: only one gets it.
- The 11th join try in a minute gets 429.

## Phase 3: live play

**Files**

- New package `@fastify/websocket`, registered in `buildApp` with `options: {maxPayload: 1024}`.
- `api/src/modules/matches/match.socket.ts`: the socket route. Session guard and "is in this match" run before the socket opens. Attach the message listener at once, before any `await`, or messages get lost ([docs](https://github.com/fastify/fastify-websocket)).
- `api/src/modules/matches/match-messages.ts`: zod schemas of the messages.
- `api/src/modules/matches/live-match.ts`: `start`, `roll`, `move`, `playAgain`, and the timers.
- `api/src/modules/matches/cleanup.ts`: at the start and each hour, deletes matches with no activity for 24 hours that have nobody online, and profiles unused for 12 months. Stops in `onClose`.
- `api/src/app.ts`: own `preClose` that closes the sockets with 1012.
- `api/nginx/ludo.conf`: `Upgrade` and `Connection` headers. Today `Connection ""` blocks WebSockets. Use a `map` with a name that starts with `ludo_`, as nginx is shared with other sites. Plain requests keep the empty `Connection`.

**Rules**

- Order of each step: check, decide, save (`where version = <old>`), then send. A failed save changes nothing in memory, sends nothing, is logged, and a timed step tries again after 1 second.
- Saved state is `after ?? match`, as offline. So a restart in the middle of a roll keeps that roll. Load with a die goes to `choose`, without one to `awaitRoll`.
- Timers run only while a person is online. That is the pause. On return, the step or the 20 seconds start again.
- 20 seconds over: `isBotPlaying` is true until the turn passes to another seat.
- Person removed in their own turn: the seat becomes a bot in `match` and `after`, and the current step starts again as a bot step.
- Host away for 60 seconds: the next online person in turn order is host. Host leaves for good: at once.
- A new socket of the same person closes the old one with 4001.
- Game over: status `finished`, `last_active_at` is set.
- No new roll on reconnect, ever.

**Done when**, by tests with fake time and `app.injectWS`

- Two people play a full game to the end, with bots in the other seats.
- Double tap, old version, tap out of turn, illegal token, broken message, too big message: nothing changes.
- 20 seconds over: a bot plays the turn. The next turn of that person waits again.
- Remove player, host away, host leaves, all leave and come back, last one leaves for good.
- New `LiveMatches` on the same database in the middle of a roll: same die after it.
- Failed save: nobody gets a message.

## Phase 4: online play in the app

**First:** invoke the skill `frontend-design:frontend-design`. Add the new screens to `docs/LUDO_UI_SPEC.md` (the user allows this edit), in the same style as the others. What the spec already fixes wins.

**Packages:** `http`, `web_socket_channel` (`IOWebSocketChannel.connect` takes `headers` and `pingInterval`), `flutter_secure_storage` (needs Android 6, check `flutter.minSdkVersion`), `share_plus`.

**Game code**

- `mobile/lib/engine/ludo_match.dart`, `seat.dart`: `fromJson` also reads a finished match. Then the last place has a rank with tokens not at Home. `readSavedMatch` keeps refusing a finished match.
- `mobile/lib/features/game/turn.dart`: new fields `mySeat` (null offline) and `isBotPlaying` (false offline). New getter `isMine`: the active seat is a person, no bot plays for them, and `mySeat` is null or that seat. `canRoll` uses it.
- `mobile/lib/features/game/game_board.dart`: `canChoose` uses `turn.isMine`.
- `mobile/lib/features/game/turn_text.dart`: another person's turn says "Waiting for <name>". A bot playing for a person says so.
- `mobile/lib/features/game/game_provider.dart`: `GameNotifier` becomes abstract with `roll` and `chooseToken`. Today's code moves to `local_game.dart` as `LocalGame`, with `hold` and `release`. `gameProvider` gets `dependencies: const []`, which Riverpod needs for an override in a nested scope ([docs](https://riverpod.dev/docs/concepts2/scoping)).
- `mobile/lib/features/game/game_view.dart` (new): the shared part of `GameScreen`: sounds, `isGameUnderWay`, the switch to `GameOverScreen`. `GameScreen` keeps saving, holding and "Save & Exit".

**Online code**

- `mobile/lib/core/online/api_address.dart`: `String.fromEnvironment('API_ADDRESS')`, by default `https://api-ludo.harrsh.com`.
- `mobile/lib/core/online/api_client.dart`: HTTP with the two headers, a 10 second limit, and errors by `code`.
- `mobile/lib/core/online/session.dart`: token in secure storage. A guest profile is made at the first online action, not at app start. A token that cannot be read counts as signed out, and must not stop the app from opening.
- `mobile/lib/core/online/match_socket.dart`: connects, reads messages, and connects again after 1, 2, 4, 8, then 15 seconds, each with a random part. Closes in the background and connects at once on return. After a failed connect it asks `GET /matches/current`, to know if the game still exists.
- `mobile/lib/features/online/online_game.dart`: `OnlineGame extends GameNotifier`. Fills `Turn` from the `turn` message, and sends taps. After a tap it takes no second one until the next message. A message with a lower version is dropped.
- A changed name in Settings is sent with `PATCH /players/me` if a profile exists.

**Screens**, all with `AppScreen` and the shared widgets, addresses in `AppRoute`

- Home: a second button "Play Online". With an open online game, a card to return to it. The offline Resume card stays.
- Play Online: "Create Game", and a field for the 6 digit code with "Join".
- Lobby: the code in big digits, "Share", the people with color and host mark, color pick (reuse `color_sheet.dart`), "Start" for the host. Start is off until 2 people are in and all have a color. The host can remove a person.
- Online game: the Game screen, plus time left of the 20 seconds, a mark on people who are away, "Reconnecting..." when the socket is down, and for the host a way to remove a player with a question first.
- Back in a game: "Leave" (the seat stays) or "Leave for good" (a bot takes it).
- Game over: "Play Again" for the host. Others see that the host can start again.
- Errors in simple words: no network, wrong code, game full, removed, opened on another phone, please update.

**Other**

- `mobile/android/app/src/main/AndroidManifest.xml`: `INTERNET` permission.
- `scripts/dev.sh`: option `--local-api`: `adb reverse tcp:8000 tcp:8000` and `--dart-define=API_ADDRESS=http://127.0.0.1:8000`. Check that plain `http` works on the phone.
- `mobile/CLAUDE.md`: new widgets and helpers in its table.

**Done when**

- All old tests pass, with no change in what they check. 100% line coverage.
- Widget tests with a fake server: lobby, a turn that is mine, a turn that is not, time over, reconnect, removed, game over.
- The user plays a game on two phones against the local server.

## Phase 5: link and Google login

**Ask the user first for**

- The OAuth client ID of type web, from Google Cloud. Also Android clients with the SHA-1 of the upload key and of the app signing key.
- The SHA-256 of the app signing key: Play Console, Release > Setup > App signing.

**Link** `https://ludo.harrsh.com/join/123456`

- `web/public/.well-known/assetlinks.json` with package `com.harrsh.ludo`. Served as `application/json`, no redirect. The upload key fingerprint can be added next to it for test builds.
- `AndroidManifest.xml`: `flutter_deeplinking_enabled` on, and an `autoVerify` filter for `https`, `ludo.harrsh.com`, `/join/`.
- `mobile/lib/core/router.dart`: today `overridePlatformDefaultLocation` always opens Home. Keep that, except when the start address is exactly `/join/` and 6 digits. All other addresses still open Home, as another app can send any address.
- The code must survive the name screen on the first start. Opening a link shows the Play Online screen with the code filled in, and joins only after a tap on "Join".
- `mobile/CLAUDE.md` and the comments in the manifest and router: the rule becomes "only `/join/` with 6 digits".
- `web/public/join.html`: the code, "Open the link again after installing", and a Play Store button. No JavaScript.
- `api/nginx/ludo.conf`: a location for `/join/` and 6 digits that serves `join.html` and puts the code in with `ssi`. Page is not indexed by search engines.

**Google login**

- Server: `POST /sessions/google` in `sessions.service.ts`. Use `jose` (`createRemoteJWKSet` with its time limit, `jwtVerify`), as `google-auth-library` documents no time limit. Keys: `https://www.googleapis.com/oauth2/v3/certs` (check). Check signature, `aud`, `iss` (`accounts.google.com` or `https://accounts.google.com`) and `exp`. Store only `sub`, no email.
- `GOOGLE_CLIENT_ID` in `api/src/config.ts`, `api/docker-compose.yml` and the README. It is not a secret.
- What happens:
  - `sub` is new, with a guest session: this profile gets the `sub`.
  - `sub` is new, no session: new profile with the sent name.
  - `sub` is known: new session for that profile. The guest profile of this phone is deleted. If that guest is in an open game: 409 `IN_A_MATCH`.
- App: `google_sign_in` 7. `initialize(serverClientId:)` once, then `authenticate()`, then `account.authentication.idToken`. A cancel throws `GoogleSignInException` with code `canceled`: show nothing.
- Settings: "Sign in with Google" or "Sign out", and "Delete online profile" with a question first.
- Google login stays optional everywhere.

**Done when**

- Server tests with own keys: good token, wrong `aud`, wrong `iss`, expired, wrong signature, and each case above.
- Router tests: a good link, a bad link, a link on the first start.
- The user tests on a phone: link with the app installed, link without it, login, reinstall and login again, delete profile.

## Phase 6: release

- `web/public/privacy.html`: today it says the game collects nothing. New: name, Google id, game data, IP address in logs, how long each is kept, how to delete. New change date.
- `web/public/delete-profile.html`: how to delete in the app, and by email. Google Play needs this page.
- `docs/store/listing.md`: online play in the text, Data safety, login, deletion page, audience 13+, players share names with each other. Then tell the user which Play Console forms to fill.
- `mobile/pubspec.yaml`: new version. `docs/store/release-notes/<version>.md`.
- `docs/api-release.md`: tests for the socket and the link. `docs/server.md`: how to see live matches in the logs, with no names or codes.
- `api/scripts/load-test.ts`: many fake matches against the local server only. Report matches, memory, CPU and answer times. Capacity is unknown until then. Never aim it at the live server.
- Log lines for connect, close with code, match start and match end, with ids only.
- README: how to run online play locally.
- Delete `docs/online-plan.md`. Update the memories, then `serena memories check`.
- Deploy only when the user asks, by `docs/api-release.md`. Its open steps are for the user: DNS for `api-ludo`, Infisical project, R2 bucket, firewall.

**Done when**

- Full gate passes, and `pnpm audit --prod` in `api/` is clean.
- The user tests on two phones: create, share, join, play to the end; airplane mode for 10 seconds; the offline game with no network.

## Report after each phase

- What was built. What was searched, reused and centralized.
- Test, lint and build results as they are.
- Skipped, not checked, and changes from this plan with the reason.
- 1 to 3 steps for the user to test by hand.

## Risks

- Rules drift between Dart and TypeScript: covered by the shared cases.
- The split of `GameNotifier` breaks the offline game: covered by its existing tests.
- Many phones of one mobile network share an address, so the limit of 10 a minute can hit real people. Watch 429 answers after release.

## Sources

- [@fastify/websocket](https://github.com/fastify/fastify-websocket), [ws heartbeat](https://github.com/websockets/ws), [nginx WebSocket](https://nginx.org/en/docs/http/websocket.html), [Cloudflare WebSockets](https://developers.cloudflare.com/network/websockets/)
- [OWASP WebSocket security](https://cheatsheetseries.owasp.org/cheatsheets/WebSocket_Security_Cheat_Sheet.html), [Google ID token check](https://developers.google.com/identity/gsi/web/guides/verify-google-id-token), [google_sign_in](https://pub.dev/packages/google_sign_in)
- [Android app links](https://developer.android.com/training/app-links/configure-assetlinks), [Flutter app links](https://docs.flutter.dev/cookbook/navigation/set-up-app-links)
- [Account deletion rule](https://support.google.com/googleplay/android-developer/answer/13327111), [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335)
