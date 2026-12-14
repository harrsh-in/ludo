# Claude Code operations

/next-task works one task from docs/plan/board.md: choose the next ready task, ask the owner about doubts, implement, fix any bug or stale text found on the way, verify, update the board, report. Six review skills read the relevant docs and report findings: /turn-audit, /recovery-review, /board-review, /data-review, /device-budget and /scope-check. All seven set `disable-model-invocation: true`, so only a user starts them and their descriptions stay out of context.

Path-scoped rules in .claude/rules load when Claude reads or edits a matching file. Policies live in docs. Rules only point at them.

## Hooks

The PostToolUse hook checks an edited file after Write or Edit. Stop runs the complete bounded check. Both call the same local Node script, which needs Node.js 20+ and built-in modules only.

The check discovers docs, rules and skills, rejects broken local links and missing referenced paths, validates skill and rule frontmatter, rejects wildcard permissions and bypass mode in project settings, maps each confirmed P requirement to existing acceptance IDs, and validates the delivery board: dependencies only on earlier tasks, known tests, no task started before its dependencies are done, blocked tasks listed as waiting on the owner, and every acceptance case owned by a task. It reads project files and hook input without persisting either. It neither executes edited files nor uses the network. Errors go to stderr. Findings block once at Stop. The stop_hook_active guard prevents a retry loop. A manual run returns a nonzero status on findings.

Limitations: edits made through Bash do not trigger PostToolUse, so Stop and manual runs remain necessary. This is a consistency check, not a security boundary or a complete Claude schema validator.

Verify the checker after changing it:

```sh
node .claude/hooks/check.cjs
cd /tmp && CLAUDE_PROJECT_DIR="$OLDPWD" node "$OLDPWD/.claude/hooks/test-check.cjs"
```

The fixture test copies the project to a temporary directory, runs both hook modes from another working directory, includes failing cases, and deletes the copy.

Use /hooks after trusting the repository. Existing enterprise policy may block hooks. Merge by event and preserve existing handlers. Use .claude/settings.local.json for machine preferences and keep that file untracked.

## Memory

Serena memories in .serena/memories/decisions/ are the only project memory. One file per domain: product scope, game rules, turns and quitting, bots and seats, identity and access, ads and audience, infrastructure, data retention. Each holds current owner decisions only. Specifications, evidence and open questions stay in docs. Claude auto memory is disabled by `"autoMemoryEnabled": false` in .claude/settings.json. The check rejects a memory over 2 KiB or 40 lines, history wording such as "previously", and settings that re-enable auto memory. Memories written through Serena bypass PostToolUse, so the Stop check covers them.

## Plugins

### skill-creator · installed at project scope, 14 December 2026

| Item | Evidence |
|---|---|
| Source | `skill-creator@claude-plugins-official`, marketplace `anthropics/claude-plugins-official` |
| Publisher and license | Anthropic. Apache-2.0. |
| Revision | `c976f697a0dd`, reported by `claude plugin list --json`. The plugin manifest has no version field. |
| Contents | One skill, three grader prompts, Python scripts and HTML viewers. No hooks, MCP servers, settings or permissions. The installed cache matched the reviewed marketplace files. |
| Configured | `.claude/settings.json` gained `"enabledPlugins": {"skill-creator@claude-plugins-official": true}`. |
| Loaded | Not in the installing session. Confirm in a fresh session with /plugin and /skills. |

Behaviour that needs care. These run only when the skill asks and you approve:

- `run_eval.py`, `run_loop.py` and `improve_description.py` launch nested `claude -p` processes. They consume usage and remove the nesting guard. Ask the owner before running them.
- `eval-viewer/generate_review.py` starts a localhost server. It first stops any process listening on the chosen port. Pick an unused port.
- The HTML viewers load Google Fonts and a SheetJS script from public CDNs.
- `quick_validate.py` needs PyYAML.

Each clone installs it once:

```sh
claude plugin marketplace add anthropics/claude-plugins-official   # only if missing
claude plugin install skill-creator@claude-plugins-official --scope project
```

Removal: `claude plugin uninstall skill-creator@claude-plugins-official --scope project`, then confirm the `enabledPlugins` entry is gone from .claude/settings.json.

### frontend-design · installed at user scope by the owner, 14 December 2026

| Item | Evidence |
|---|---|
| Source | `frontend-design@anthropic-plugin-directory` |
| Revision | `1.1.1-c976f697a0dd`, reported by `claude plugin list --json` |
| Scope | User scope on the owner's machine. Not in .claude/settings.json, so not project configuration. |
| Contents | One skill with visual design guidance, written for web pages. Used once to plan the match screen look recorded in [design](../design/system.md) (D30). |

Removal: `claude plugin uninstall frontend-design@anthropic-plugin-directory --scope user`.

### Not installed

- Superpowers: adds a second mandatory workflow. No documented gap.
- Plugins installed at user scope on one machine are not project configuration. Do not rely on them in project instructions.

Record future candidates here with date, source, revision, scope, status, evidence and removal method. Do not paste local paths containing personal identifiers or secrets.

## Manual discovery check

In a fresh Claude Code session at the repository root:

1. Trust the folder. Run /hooks and confirm PostToolUse `Write|Edit` and Stop handlers that call check.cjs.
2. Run /skills and confirm the six project skills and skill-creator.
3. Run /plugin and confirm skill-creator at project scope with no errors.
4. Open a file in docs/product and confirm the product rule loads, for example with /memory.
