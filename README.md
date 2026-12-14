# Ludo

A Ludo game for Indian families and friends. Flutter app, Android first, with a Fastify server. Design and documentation stage: no app or server code yet.

- [Product brief](docs/product/brief.md), [game rules](docs/product/rules.md) and [turn timing](docs/product/turns.md)
- [Open questions](docs/product/open.md) and [decision log](docs/architecture/decisions.md)
- [Acceptance cases](docs/testing/acceptance.md) and [delivery board](docs/plan/board.md)

## Claude Code setup

Needs Node.js 20+ for the project checks. Review `.claude/settings.json` and `.claude/hooks/` before trusting the folder.

```sh
node .claude/hooks/check.cjs
claude plugin install skill-creator@claude-plugins-official --scope project   # once per clone
```

Start the next board task with /next-task. Review skills are manual too: /turn-audit, /recovery-review, /board-review, /data-review, /device-budget, /scope-check. See [tooling](docs/research/tooling.md) for hooks, plugins and memory.
