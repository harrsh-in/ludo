# Ludo

Ludo game app in Flutter (Android first, iOS later) with a Fastify server in TypeScript. Planned monorepo with Turborepo and pnpm: `apps/mobile` (Flutter), `apps/server` (Fastify), `packages/rules` (shared JSON rule fixtures). No app or server code exists yet.

## Where things live
- Owner decisions: Serena memories `decisions/*`. Claude auto memory is off.
- Requirements: docs/product/brief.md. Game rules: docs/product/rules.md. Turn timing: docs/product/turns.md. Unresolved questions: docs/product/open.md.
- Design: docs/design/system.md. Server authority and recovery: docs/architecture/recovery.md. Data and retention: docs/database/model.md.
- Acceptance cases: docs/testing/acceptance.md. Decision log: docs/architecture/decisions.md.
- Task board: docs/plan/board.md. `/next-task` works the next ready task. Update a task's status in the same change as its work.

## Rules
- Ask the owner before deciding gameplay, identity, data retention, ads, new services or costs.
- When the owner decides, overwrite the matching Serena memory (current state only, under 2 KiB) and add a decision log entry.
- A requirement or rule change updates its acceptance case in the same edit.
- The online server is authoritative. Offline play needs no login, ads or network.

## Commands
- Docs and Claude config check: `node .claude/hooks/check.cjs`. It also runs as a hook.
- After editing .claude/hooks: `node .claude/hooks/test-check.cjs`
