---
title: Configuration, Startup and Shutdown
---

# Configuration, startup and shutdown

## Environment

- Env is parsed once at startup into a typed `ApiEnv` (`src/config.ts`). Pass it into `buildApp`. Do not read `process.env` inside routes or plugins.
- Fail fast: invalid env stops startup with a clear message.
- Never log secrets. Never commit `.env`.

## Server options (set in `buildApp`)

- `trustProxy`: set only to known proxy addresses. Wrong value makes `request.ip` and `request.host` spoofable.
- `requestTimeout`: bound slow clients (30s here).
- `bodyLimit`: default 1 MiB. Raise per route only when needed.
- `forceCloseConnections: 'idle'`: closes idle keep-alive on shutdown.
- Listen on `0.0.0.0` in containers, not `localhost`.

## Startup

- Use `onReady` to check the database before accepting traffic. Fail startup if a check fails.
- Run migrations as a separate step (`pnpm migration:apply`), not inside request handling.
- `/live`: must stay cheap. It checks neither Postgres nor Redis. `/health` checks both.

## Shutdown

- On `SIGTERM`/`SIGINT`: call `await fastify.close()` once. It runs `onClose` hooks and drains requests.
- Close pools in `onClose`, in reverse order of opening.
- Set a hard exit timer so a stuck connection cannot hang the process.
- Exit non-zero if startup or shutdown fails.
