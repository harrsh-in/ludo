# API

Ignore `mobile/`. It is the Flutter app.

The server of online play (`../docs/ONLINE.md`). The offline game does not use it. Change it only when the user asks.

## Always enforced

These rules apply to every task in this folder, including plan mode, planning, review and editing.

- Before any plan or edit, invoke the `fastify-api` skill and read the matching file in `.claude/skills/fastify-api/rules/`.
- If a planned change breaks a rule, stop and tell the user. Do not continue silently.
- Never log values that a user typed. A Postgres error has them in `detail` (`src/lib/logger.ts`).
- Every call to an outside service needs a time limit.
- A socket can close while a save waits: read who is online (`Connections`) before the first `await` of an action that depends on it.
- After a change, run `pnpm run check-types` and `pnpm run lint` in `api`.

## Never build these by hand

| Need | Use |
| --- | --- |
| An expected error, input of a request | `AppError`, `parseInput` |
| A rate limit, the one of a scope, the tight one of sign up and join | `perMinute`, `scopeLimit`, `strictLimit` |
| A route that needs a signed in player | the scope of `addSessionGuard` in `app.ts`, then `request.session` |
| The app's protocol version | `requireProtocol` |
| A person's name in a request | `playerName` |
| The session of a request that may have none | `requestSession` |
| A route only the app from Google Play may call | `provenLimit` |
| A Play Games code, which profile it gets | `readPlayGamesId`, `signInWithPlayGames` |
| The one open game of a person, the matches they are in | `openMatch`, `openLiveMatch`, `requireNoOpenMatch`, `joinedBy` |
| Any change of a match | `liveMatches.find`, then its `LiveMatch` |
| Socket messages and close codes | `modules/matches/match-messages.ts` |
| Who of a match is online | `Connections` |
| A timer that can be started again | `Countdown` |
| Turn order of people, their seats at a start | `personAfter`, `seatsFor` |
| A match code, its length, a bot's name | `drawCode`, `freeCode`, `codeLength`, `freeBotName` |
| The record a write gave back | `savedRecord` |
| A time column | `moment` |
| Tests: app, database, quiet logger | `buildTestApp`, `createTestDatabase`, `testLogger` |
| Tests: HTTP calls as the game makes them, signed in guests | `createTestApi` |
| Tests: a person's socket, waiting for it with fake time, a link with no socket | `openSocket`, `until`, `testLink` |
| Moves, captures, places, turns, a seat given to a bot | `engine/ludo-match.ts` |
| Board numbers, seat colors, safe squares | `engine/board.ts` |
| The turn, bot steps and their times | `engine/turn.ts`, `engine/step-times.ts` |
| Randomness of a match | `engine/secure-random.ts` |
| Tests: a match, the cases shared with the app | `matchOf`, `engineCases` |
