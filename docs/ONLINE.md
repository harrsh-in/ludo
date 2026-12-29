# Online play

The one source of truth for online play. The game rules are in [LUDO_RULES.md](LUDO_RULES.md). One word per thing: `match` in code, tables and addresses, "game" in text for players.

## User decisions

- Guest play, and optional sign in with Google Play Games. No other login: no Google Sign-In, no email and password.
- Play Games sign in keeps only the profile: same name and running game on a new phone.
- Join by link or 6 digit code, one code per game for everyone. No games with strangers.
- Bots fill empty seats and are marked as bots.
- 20 seconds to act. After that a bot plays that turn only. The next turn waits for the player again.
- The host can remove a player during a game. A bot then plays that seat to the end.
- Host away for 60 seconds: the next online player becomes host and stays host.
- Everyone away: the game pauses, and is deleted after 24 hours.
- No chat of any kind, emojis included.
- Only the game installed from Google Play can make, sign in or delete a profile, or make or join a game.
- Play Store audience: 13 and above.

## Smaller choices

- The 20 seconds count for each tap needed (a roll, or a token pick). When they run out, the bot plays the rest of that turn, bonus rolls included.
- A game needs at least 2 people and has at most 4. Each picks a free color in the lobby, as no color is preset. Bots take the rest.
- The code works only in the lobby. It is removed when the game starts.
- One open game (lobby or playing) per person.
- Closing the app, or "Leave" in a game under way, keeps the seat. Home shows a row to return. The `×` of that row quits for good: the seat goes to a bot, or is free again in the lobby. Back in the lobby quits too.
- A host who quits a lobby ends it for everyone. A host who is only away does not.
- A removed player cannot join that game again. One removed while their phone was away reads "This game has ended.", not that the host removed them.
- A seat that becomes a bot takes a free name of Kabir, Rohan, Kiara, Navya. A seat that already has its place keeps its name and is still shown as a person, not a bot.
- "Play Again" (host only) brings the people who are online back to the lobby, with a new code. They keep their colors.
- The last person leaves for good: the game is deleted.
- A profile unused for 12 months is deleted.

## Rules in two places

- The offline game plays by the Dart rules (`mobile/lib/engine`), the server by their TypeScript port (`api/src/engine`).
- [engine-cases.json](engine-cases.json) holds the step times and the test cases that must pass in both.
- After a change of the rules or a step time: `cd mobile && flutter test tool/engine_cases_test.dart`, then `bash scripts/check.sh`.

## Contract

### Link

- `https://ludo.harrsh.com/join/<code>`, shared from the lobby with the code.
- App installed: opens Play Online with the code filled in. It joins only after a tap on "Join". On the first start the code waits behind the name screen.
- Not installed: `web/public/join.html` shows the code, "Open the link again after installing" and a Play Store button. No JavaScript.
- Only `/join/` with exactly 6 digits opens a screen. Every other address from outside opens Home.
- Android opens the app for the link only if `web/public/.well-known/assetlinks.json` has the SHA-256 of the key the app is signed with. It holds the upload key, for builds made here, and the app signing keys of Google, for installs from Google Play.

### Play Games sign in

- Play Games signs a player in by itself when the app starts. The app has no sign out: that is in the settings of the phone.
- While signed out, Settings has "Sign in with Play Games" (user choice). The profile is linked the next time Play Online is opened.
- On the first start, a player who has not linked Play Games is asked to. Linked then or already before, the name screen comes filled with the Play Games name, cut to 14 letters (user choice). It can be changed, and nothing reaches the server.
- The profile reaches the server only when Play Online is opened, never from the offline game. With no sign in, a refused code or no answer, the person plays as a guest.
- The server swaps the one time code of the app for the player ID at Google, and keeps only that ID. It needs `PLAY_GAMES_CLIENT_ID` and `PLAY_GAMES_CLIENT_SECRET`, of the game server credential in Play Console.
- A new player ID: a guest's profile takes it, and with no guest a new profile is made.
- A known player ID: its profile is used, and the guest profile of the phone is deleted. A guest in an open game: 409 `IN_A_MATCH`, and nothing changes.
- The app then takes the name of the profile, and opens its running game.
- Settings has "Delete online profile", with a question first.
- In the app: the project ID in `res/values/strings.xml`, the client ID in `lib/core/online/play_games.dart`. Neither is a secret.

### Every request

- Header `X-Ludo-Protocol: 1`. Lower than the server accepts: 426 `UPDATE_REQUIRED`. Not asked on `/live` and `/health`.
- Header `Authorization: Bearer <token>`, except on `POST /players`. On `POST /sessions/play-games` it is optional. Missing or wrong: 401 `SIGNED_OUT`.
- Errors are `{code, message}` through `AppError`. Over a limit: 429 `TOO_MANY_REQUESTS`.

### Proof of Google Play

- `POST /players`, `POST /sessions/play-games`, `DELETE /players/me`, `POST /matches` and `POST /matches/join` need the header `x-integrity-token`, a token of the [Play Integrity standard API](https://developer.android.com/google/play/integrity/standard). Every other request, the socket included, needs the session token only.
- Its `requestHash` is the SHA-256, in hex, of method, path and body as sent, joined by line breaks, and then the value of `Authorization` when it is sent, so a proof of one login works for no other. The server makes it from the request it got, never from a hash of the client.
- Accepted only when all hold: package `com.harrsh.ludo` (both fields), the same hash, at most 5 minutes old, `PLAY_RECOGNIZED`, a certificate of the app signing keys of Google, `MEETS_DEVICE_INTEGRITY` and `LICENSED`. The upload key and debug keys are never accepted.
- A build older than `minVersionCode` (`api/src/modules/integrity/verdict.ts`): 426 `UPDATE_REQUIRED`. Raise it only once the newer build is live in Google Play.
- No token or a wrong one: 403 `INTEGRITY_FAILED`. Google cannot be asked (error, time limit, quota, wrong key, odd answer): 503 `INTEGRITY_UNAVAILABLE`, and nothing passes.
- The optional verdicts are all on in Play Console, and enforced (user choice):
  - An emulator of Google Play Games for PC (`MEETS_VIRTUAL_INTEGRITY`): 403 `PHONE_ONLY`.
  - Play Protect turned off (`POSSIBLE_RISK`), not yet scanned (`NO_DATA`) or harmful apps found (`MEDIUM_RISK`, `HIGH_RISK`): 403 `PLAY_PROTECT`.
  - An app from outside Google Play can see or control the screen (`UNKNOWN_CAPTURING`, `UNKNOWN_CONTROLLING`): 403 `RISKY_APP`, or draw over it (`UNKNOWN_OVERLAYS`): 403 `OVERLAY_APP`. Apps from Google Play or the phone maker pass, such as a screen recorder, and so does an empty answer, which Google gives where it does not check.
  - No `MEETS_STRONG_INTEGRITY`, on every Android version: 403 `OLD_SECURITY_UPDATE`. From Android 13 on this also means no security update in the last year.
  - Recent device activity `LEVEL_3` or `LEVEL_4`, more than 25 proofs in an hour: 429 `TOO_MANY_CHECKS`.
  - Recent device activity, Play Protect or app access risk missing or `UNEVALUATED`: 503 `INTEGRITY_UNAVAILABLE`.
- Each token works once, and one address gets Google asked 200 times a day (429 `TOO_MANY_CHECKS`), as the daily quota of Google is shared by all. Both are counted with the rate limits in Redis, and while Redis is down nothing passes.
- Where Google can fix a refusal, the app shows Google's own screen before its words.
- It is checked after the rate limit and before any database work, so junk cannot use up the daily quota of Google quickly.
- Checked only with `NODE_ENV=production`, which does not start without `PLAY_INTEGRITY_SERVICE_ACCOUNT`. So the live server refuses a build made on this computer: for online play with one, use `bash scripts/dev.sh --local-api`.
- The app prepares as Play Online opens, never from the offline game. With no token it still sends the request, and the server decides.
- The Google Cloud project is `harrsh-ludo`. Its number is in `mobile/lib/core/online/play_integrity.dart`, the accepted keys in `api/src/modules/integrity/verdict.ts`. Neither is a secret.

### HTTP

| Request | Body | Answer | Errors |
| --- | --- | --- | --- |
| `POST /players` | `{name}` | 201 `{player, token}` | Of the proof |
| `GET /players/me` | | `{player}` | |
| `PATCH /players/me` | `{name}` | `{player}` | |
| `DELETE /players/me` | | 204 | Of the proof |
| `POST /sessions/play-games` | `{authCode, name}` | `{player, token}` | 401 `PLAY_GAMES_REFUSED`, 409 `IN_A_MATCH`, those of the proof |
| `POST /matches` | | 201 `{matchId}` | 409 `IN_A_MATCH`, those of the proof |
| `POST /matches/join` | `{code}` | `{matchId}` | 404 `CODE_NOT_FOUND`, 409 `MATCH_FULL`, 409 `IN_A_MATCH`, 403 `REMOVED`, those of the proof |
| `GET /matches/current` | | `{matchId, isStarted, isHost}`, or `{matchId: null}` | |
| `DELETE /matches/current` | | 204, also with no open game | |
| `GET /matches/:matchId/socket` | | WebSocket | 404 `MATCH_NOT_FOUND`, also for a person who is not in it |

- Errors of the proof: see [Proof of Google Play](#proof-of-google-play).
- `player` is `{id, name, hasPlayGames}`.
- `name`: trimmed, 1 to 14 letters as a person sees them (at most 100 characters), no control characters. 14 is `playerNameMaxLength` in `mobile/lib/core/player_name.dart`.
- `code`: exactly 6 digits, as text, as it can start with 0.
- A started or unknown code gives the same `CODE_NOT_FOUND`.
- A join of the lobby the person is already in succeeds again, as after a lost answer or a second tap on the link.

### Phone to server, on the socket

- Lobby: `{type: "pickColor", color}`, `{type: "start"}` (host).
- Game: `{type: "roll", version}`, `{type: "move", version, token}`.
- Both: `{type: "removePlayer", playerId}` (host), `{type: "leave"}` (sent by app 2.0.0 only, as later ones use `DELETE /matches/current`).
- After the end: `{type: "playAgain"}` (host).

### Server to phone, on the socket

- `{type: "lobby", code, hostId, people}`
- `{type: "turn", version, phase, match, after, token, die, waitMs, timeLeftMs, isBotPlaying, hostId, people}`
- `{type: "error", code, message}`
- `people`: `[{playerId, name, color, isOnline}]`. `color` is null until picked.
- A color is `RED`, `GREEN`, `YELLOW` or `BLUE`, as in the saved form.
- `phase`: the names of `TurnPhase` in `mobile/lib/engine/turn_phase.dart`.
- `match` and `after`: the saved form of [LUDO_RULES.md](LUDO_RULES.md) section 9. `after` is null unless a roll or move is under way.
- `waitMs`: what is left of this step, or null while it waits for a tap. `timeLeftMs`: what is left of the 20 seconds, or null.
- `isBotPlaying`: the 20 seconds ran out, and a bot plays this turn for the person.
- On connect, the server sends one `lobby` or `turn` message at once.

### Rules of the socket

- The seat comes from the login, never from the message.
- `version` goes up by 1 at every save. An action with another version, in a wrong phase, or from the wrong person is ignored, with no error. This covers double taps.
- A message that does not fit its zod schema: `error`, and nothing changes.
- The phone shows each step for its `waitMs` before the next one, and jumps to the newest when more than 3 seconds behind.
- A tapped token moves on the phone at once. The next message of the server is always right.
- Close codes: 1012 server restarts, 1008 too many messages, 4001 opened on another phone, 4002 removed by the host, 4003 left for good, 4004 profile deleted. A message over 1024 bytes closes with 1009, and the phone connects again.
- The phone connects again after any other close, and after 1012. Never after 1008, 4001, 4002, 4003 and 4004.

### Limits

- `POST /players`, `POST /sessions/play-games`, `DELETE /players/me`, `POST /matches`, `POST /matches/join`: 10 a minute for each address. All other requests: 60.
- Socket: message size at most 1024 bytes, at most 20 messages in 10 seconds.
- Ping every 30 seconds. No pong until the next ping: the server ends the socket.

### Tables

| Table | Columns |
| --- | --- |
| `players` | `id` uuid, `name`, `play_games_id` (unique, null for a guest), `created_at` |
| `sessions` | `token_hash` (primary key), `player_id` (cascade), `created_at`, `last_used_at` |
| `matches` | `id` uuid, `code` (unique, null once started), `status` (`lobby`, `playing`, `finished`), `host_id`, `state` jsonb (null in the lobby), `version`, `last_active_at` |
| `match_players` | `match_id` + `player_id` (primary key, both cascade), `color` (null until picked), `joined_at`, `removed_at` |

- `color` is unique in a match among people who are not removed.