# Ludo

A Ludo game for Indian families and friends. Flutter app, Android first, with a Fastify server. Turborepo and pnpm monorepo: `apps/mobile`, `apps/server` and `packages/rules` hold skeletons; game features are not built yet.

- [Product brief](docs/product/brief.md), [game rules](docs/product/rules.md) and [turn timing](docs/product/turns.md)
- [Open questions](docs/product/open.md) and [decision log](docs/architecture/decisions.md)
- [Acceptance cases](docs/testing/acceptance.md) and [delivery board](docs/plan/board.md)

## Development

Needs Node.js 22 or later, pnpm (version pinned in `packageManager`) and Flutter stable. Run from the repository root:

```sh
pnpm install
pnpm build    # server and debug APK
pnpm test
pnpm lint
pnpm test --filter @ludo/server   # one package: @ludo/server, @ludo/mobile or @ludo/rules
pnpm --filter @ludo/server dev    # server with reload on 127.0.0.1:3000
```

GitHub Actions runs lint and test on every push to master and every pull request.

## Local database

PostgreSQL 19 runs in Docker for development. Copy `.env.example` to `.env` and set a password; `.env` is git-ignored. `POSTGRES_PORT` defaults to 5433 so it does not clash with another local PostgreSQL. The server reads `DATABASE_URL`.

```sh
pnpm db:up     # start ludo-postgres and wait until healthy
pnpm db:down   # stop it; data stays in the ludo-postgres-data volume
```

The container `ludo-postgres` binds to 127.0.0.1 only and sits on the `ludo-backend` network. Delete local data with `docker volume rm ludo-postgres-data` after `pnpm db:down`.

## Claude Code setup

The project checks need only Node.js 20 or later, with no install. Review `.claude/settings.json` and `.claude/hooks/` before trusting the folder.

```sh
node .claude/hooks/check.cjs
claude plugin install skill-creator@claude-plugins-official --scope project   # once per clone
```

Start the next board task with /next-task. Review skills are manual too: /turn-audit, /recovery-review, /board-review, /data-review, /device-budget, /scope-check. See [tooling](docs/research/tooling.md) for hooks, plugins and memory.
