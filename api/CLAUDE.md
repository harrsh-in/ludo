# API

Ignore `mobile/`. It is the Flutter app.

The server of online play (v2, `../docs/ONLINE.md`). The offline game does not use it. Change it only when the user asks.

## Always enforced

These rules apply to every task in this folder, including plan mode, planning, review and editing.

- Before any plan or edit, invoke the `fastify-api` skill and read the matching file in `.claude/skills/fastify-api/rules/`.
- If a planned change breaks a rule, stop and tell the user. Do not continue silently.
- Never log values that a user typed. A Postgres error has them in `detail` (`src/lib/logger.ts`).
- Every call to an outside service needs a time limit.
- After a change, run `pnpm run check-types` and `pnpm run lint` in `api`.

## Never build these by hand

| Need | Use |
| --- | --- |
| An expected error, input of a request | `AppError`, `parseInput` |
| A rate limit | `perMinute` |
| Tests: app, database, quiet logger | `buildTestApp`, `createTestDatabase`, `testLogger` |
| Moves, captures, places, turns, a seat given to a bot | `engine/ludo-match.ts` |
| Board numbers, seat colors, safe squares | `engine/board.ts` |
| The turn, bot steps and their times | `engine/turn.ts`, `engine/step-times.ts` |
| Randomness of a match | `engine/secure-random.ts` |
| Tests: a match, the cases shared with the app | `matchOf`, `engineCases` |
