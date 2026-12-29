---
name: fastify-api
description: Use ONLY when editing, creating, or reviewing Fastify API code in api/ (routes, plugins, hooks, services). Do NOT trigger for mobile/ (Flutter) tasks.
paths:
  - 'api/**'
metadata:
  source: https://github.com/TheCodePace/fastify-skills (trimmed for this repo)
---

# Fastify API

Scope: `api/` only. Never apply to `mobile/`.

## Project facts

- Fastify 5, ESM, TypeScript. Build with tsup, dev with tsx.
- `buildApp()` in `src/app.ts`. Every plugin is registered by hand. No autoload.
- Env is parsed in `src/config.ts` with zod.
- One package. No monorepo. Docker, ESLint, Prettier and Drizzle config are in `api/`.
- Validation: zod schemas with `parseInput` (`src/lib/parse-input.ts`). No Fastify route `schema:` and no type provider.
- Database: drizzle (`src/db/`), PostgreSQL. One schema file per table. Migrations by drizzle-kit into `api/drizzle/`.
- Sign in: a bearer token, of which only the hash is saved (`plugins/session.ts`).
- Proof of Google Play: a route that only the app from Google Play may call takes `provenLimit` (`plugins/integrity.ts`, `docs/ONLINE.md`).
- Matches: live in the memory of one process and saved before anyone hears of a change (`modules/matches/live-match.ts`). No Redis and no second process for them.
- WebSocket: `@fastify/websocket`, one route (`modules/matches/match.socket.ts`). Its guards run before the socket opens.
- Redis: what lives for a short time, now the rate limit counts (`scopeLimit`). Requests pass while it is down, and `/health` fails.
- Logger: one pino instance from `src/lib/logger.ts`, passed into `buildApp`.
- Errors: throw `AppError` (`src/lib/errors.ts`). Every error is `{code, message}`.
- Layout: `modules/<domain>/*.routes.ts` and `*.service.ts`, plus `plugins/` and `lib/`. `engine/` holds the game rules as pure functions, ported from `mobile/` (`docs/ONLINE.md`).
- Tests: vitest, files next to the code (`*.test.ts`). SQL runs on PGlite, a Postgres inside the test process (`src/test/test-database.ts`), with the migrations applied.
- Not built: request schemas, response envelope, database plugin. Add them when a task needs them.

## Rules

Read a rule file only when the task touches it. Files are in `rules/`.

| File | Read when |
| --- | --- |
| `route-best-practices.md` | adding or changing routes |
| `clean-architecture.md` | deciding where code goes (route, service, lib) |
| `encapsulation.md` | writing plugins, using `fastify-plugin`, scoping guards |
| `decorators.md` | decorating instance/request/reply, typing with `declare module` |
| `hooks-lifecycle.md` | adding hooks (`onRequest`, `onSend`, `onReady`, `onClose`) |
| `error-handling.md` | throwing errors, changing error handler |
| `content-type-parser.md` | custom body parsers, body limits |
| `cors-security.md` | CORS, origin/host checks, security headers |
| `logging.md` | logging, redaction |
| `configuration.md` | env, server options, startup, shutdown, health |
| `performance.md` | slow handlers, streaming, limits, queries |
| `testing.md` | writing tests |
