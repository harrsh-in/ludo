# Ludo

A Ludo game for Indian families and friends. Flutter app, Android first, with a Fastify server. Design and documentation stage: no app or server code yet.

- [Product brief](docs/product/brief.md), [game rules](docs/product/rules.md) and [turn timing](docs/product/turns.md)
- [Open questions](docs/product/open.md) and [decision log](docs/architecture/decisions.md)
- [Acceptance cases](docs/testing/acceptance.md) and [delivery board](docs/plan/board.md)

## Local database

PostgreSQL 19 runs in Docker for development. Copy `.env.example` to `.env` and set a password; `.env` is git-ignored. `POSTGRES_PORT` defaults to 5433 so it does not clash with another local PostgreSQL. The server reads `DATABASE_URL`.

```sh
pnpm db:up     # start ludo-postgres and wait until healthy
pnpm db:down   # stop it; data stays in the ludo-postgres-data volume
```

The container `ludo-postgres` binds to 127.0.0.1 only and sits on the `ludo-backend` network. Delete local data with `docker volume rm ludo-postgres-data` after `pnpm db:down`.

## Claude Code setup

Needs Node.js 20+ for the project checks. Review `.claude/settings.json` and `.claude/hooks/` before trusting the folder.

```sh
node .claude/hooks/check.cjs
claude plugin install skill-creator@claude-plugins-official --scope project   # once per clone
```

Start the next board task with /next-task. Review skills are manual too: /turn-audit, /recovery-review, /board-review, /data-review, /device-budget, /scope-check. See [tooling](docs/research/tooling.md) for hooks, plugins and memory.
