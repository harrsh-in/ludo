# Ludo

Ludo game app in Flutter (Android first, iOS later) with a Fastify server in TypeScript. Monorepo with Turborepo and pnpm: `apps/mobile` (Flutter), `apps/server` (Fastify), `packages/rules` (shared JSON rule fixtures). Offline play against three bots and pass-and-play on one phone are built; online features are not. Offline launches first (board milestone M13).

## Where things live
- Owner decisions: Serena memories `decisions/*`. Claude auto memory is off.
- Requirements: docs/product/brief.md. Game rules: docs/product/rules.md. Turn timing: docs/product/turns.md. Unresolved questions: docs/product/open.md.
- Design: docs/design/system.md. Server authority and recovery: docs/architecture/recovery.md. Data and retention: docs/database/model.md.
- Acceptance cases: docs/testing/acceptance.md. Decision log: docs/architecture/decisions.md.
- Task board: docs/plan/board.md. `/next-task` works the next ready task. Update a task's status in the same change as its work.

## Rules
- Ask the owner before deciding identity, data retention, ads, new services or costs.
- Gameplay details the docs leave open: decide yourself by the basic Ludo everyone knows, with no house variations, and make bots feel like a real careful person rather than a machine. Record the decision like an owner decision and name it in the report. Ask the owner only to change a confirmed rule or add a variation.
- When the owner decides, overwrite the matching Serena memory (current state only, under 2 KiB) and add a decision log entry.
- A requirement or rule change updates its acceptance case in the same edit.
- Scope is the whole project. Fix any bug or stale text the moment you find it, in any file, without asking, and mention it in the report. Owner-only decisions above still need the owner.
- The online server is authoritative. Offline play needs no login, ads or network.

## Commands
Run from the repository root. Needs Node 22 or later, pnpm (version pinned in `packageManager`) and Flutter stable.
- Install: `pnpm install`
- Build, test and lint every package through Turborepo: `pnpm build`, `pnpm test`, `pnpm lint`. CI runs lint and test on every push to master and every pull request.
- One package: append `--filter <name>`, for example `pnpm test --filter @ludo/server`. Names: `@ludo/server`, `@ludo/mobile`, `@ludo/rules`.
- Run the server with reload: `pnpm --filter @ludo/server dev`
- Local PostgreSQL: `pnpm db:up` and `pnpm db:down`. Copy `.env.example` to `.env` first.
- Docs and Claude config check: `node .claude/hooks/check.cjs`. It also runs as a hook.
- After editing .claude/hooks: `node .claude/hooks/test-check.cjs`
