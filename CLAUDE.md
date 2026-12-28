# Project instructions

## The game

Ludo, an Android game in Flutter. v1 is offline. v2, being built, adds online multiplayer next to the offline game. Before any plan or code of the game, read:

- `docs/LUDO_RULES.md`: what the game does.
- `docs/LUDO_UI_SPEC.md`: how it looks.
- `docs/build-brief.md`: scope, build order and project decisions.
- `docs/ONLINE.md`: online play, its decisions and the contract of the server.

Do not edit the two specs without the user. A spec that is unclear or wrong: ask, do not guess.

Best practices and industry standards decide the architecture, packages and code (user choice). Packages, file names and code samples in the specs and in the co-developer's prompt are suggestions. Research the official documentation before choosing, and give the source.

## Layout

- Three folders, not a monorepo. Before any plan or edit in `api/` or `mobile/`, open its `CLAUDE.md` with the built-in Read tool. A read with Serena does not count: it loads neither those rules nor the `fastify-api` skill.
- `mobile/`: the game, Flutter for Android. Own lints in `mobile/analysis_options.yaml`.
- `api/`: the Fastify API (TypeScript) of online play, one pnpm package with its own Docker, ESLint, Prettier, TypeScript and Drizzle config. The offline game does not use it. Skill: `fastify-api`.
- `web/`: the pages of `https://ludo.harrsh.com`. Plain HTML and CSS in `web/public/`, no framework and no JavaScript. The nginx of the server serves them (`api/nginx/ludo.conf`), and a deploy copies them there.
- Run the app (release build): `bash scripts/dev.sh`. Hot reload (debug build): `bash scripts/dev.sh --hot`.
- Full gate for the API and Flutter: `bash scripts/check.sh`.

## UI work

- Any UI work, in `mobile/` or `web/`, starts with the skill `frontend-design:frontend-design` (user rule): invoke it before designing or writing the UI, plans and agent briefs included.
- What `docs/LUDO_UI_SPEC.md` fixes wins over the skill's own taste. The skill decides what the spec leaves open.

## Serena

Serena MCP (TypeScript and Dart, `.serena/project.yml`, version 2 or newer) is for code symbols. Use it wherever it is better than the built-in tools.

- Its one tool, `serena_repl`, runs Python on the object `s`. It is deferred: load it and `initial_instructions` with ToolSearch before first use, and pass the session id from `initial_instructions`. Use only the facades of `s`. Line numbers are 0-based.
- Overview of a file, before reading any code file: `s.lsp.get_symbols_overview`.
- Find a function, class, type or constant: `s.lsp.find_symbol`. Read bodies only for the symbols needed.
- Find callers and usages: `s.lsp.find_referencing_symbols`, not a text search.
- Rename or delete a symbol: `s.lsp.rename_symbol`, `s.lsp.safe_delete_symbol`.
- Edit a whole function or class: `s.edit.replace_symbol_body`, `s.edit.insert_before_symbol`, `s.edit.insert_after_symbol`.
- Edit a few lines inside a symbol: `s.edit.replace_content` with `mode="literal"`, never regex.
- Type errors of a file after an edit: `s.lsp.get_diagnostics_for_file`.
- Text search: `s.fs.search_for_pattern`. File names: `s.fs.find_file`. Whole file: `s.fs.read_file`.
- Memories: `s.mem.read_memory`, `s.mem.edit_memory`, `s.mem.write_memory`.

Hooks in `.claude/hooks/` block grep and `sed`, shell reads (`cat`, `head`, `awk` and similar) of code files and memories, and in the REPL shell commands, direct file access, secret files and regex mode.

Use the built-in tools (Read, Glob, Edit, Bash) for config, Docker, YAML, JSON, SQL, markdown, `.env.example`, logs, error messages, git, build, lint and tests, and to read a full file when full context is needed. If Serena fails or returns nothing, use them too and say so.

## Planning

Plan every big task with Opus before any code change. The user approves the plan first.

- Big task: it touches more than one folder or more than 3 files, or the rule engine, the turn state machine, the saved game format or the randomness, or it has more than one sensible design. A small fix needs no plan.
- First gather on the current model: the memories, and with Serena the symbols, callers and tests the change touches.
- Then call `EnterPlanMode`. The model `opusplan` in `.claude/settings.json` runs plan mode on Opus with the same conversation. Plan from what is already there. Read again only for a missing fact, and start no agent to explore.
- The plan names each file and symbol to change, how to verify it, the risks and the open questions, so the work after it needs no new exploring.
- Use a planning agent (`model: "opus"`) only when the user asks for one or plan mode is not possible. The `Plan` agent does not get this file, so its brief holds everything: the user's words, the rules that apply, the facts from memory, each file with its role and the code that matters pasted in, the tests, what is decided and what is open. Tell it to read a file only for a fact the brief does not have.

## Errors

Fix every error, whoever caused it. Never call one pre-existing or not yours. Lint errors, type errors, build failures and failing tests all block "done".

## Reuse first (DRY)

Strict. Applies to every code change, plan and agent brief, in `api/` and `mobile/`. A change that repeats existing logic, UI or a literal is not done.

Before writing new code:

- Never build by hand what is in the table "Never build these by hand" of `mobile/CLAUDE.md` or `api/CLAUDE.md`. A new shared widget or helper goes into that table in the same change.
- Search by behaviour, not only by name: `s.fs.search_for_pattern` for the call or literal you are about to write, `s.lsp.find_symbol` for likely names.
- It exists: use it. It almost fits: extend it and update its callers. Never copy it and change the copy.
- The same logic is written inline elsewhere: move it to one home, then use it in both places, in the same change.
- It does not exist: write it once. The second use gets a named home in the same change.
- Keep a repeat only if the two differ on purpose, or if sharing needs type casts or flags that make callers harder to read.

Before "done", report:

- What you searched for, what you reused and what you centralized.
- Every repeat you left, with its reason, and every repeat or misplaced file you found outside the change.

## Code size and structure

Applies to every code change, in every session.

- Write the least code that does the job. No dead code: no unused code, branches, styles, props, imports, types or files. Remove what your own change makes unused, in the same change.
- Before you finish, read your own diff and shorten it: merge steps, drop single-use variables, use destructuring and spread, use one expression where it stays clear. Shorter must stay readable.
- Add a helper or type only when it is used twice or a test needs it. Derive types from existing ones instead of writing them again.
- Tests are short too: share fixtures, one case per rule, no repeated cases.
- One job per file, named after what it holds. A file that does two jobs is split.
- One source of truth: a fact lives in one place. Never repeat a literal or copy a mapping.
- Use the framework or library tool first (Flutter, Riverpod, go_router, Fastify, Drizzle). Write your own only when none fits.
- Follow the standards of the stack: Effective Dart and the Dart lints, ESLint and Prettier. Do not invent patterns.

## Memory

Serena memory is the only project memory.

- Read `mem:core` first, then the memories it links that fit the task.
- After a task, did the user decide something new, or change an earlier decision? Write or update the memory in the same turn. Do not ask first.
- Save business rules, product decisions, constraints and why a choice was made. Do not save code details, things easy to read from code, one-off task notes, long docs, history, or anything already in a memory.
- Write only verified facts. Not sure: check code or ask.
- Keep memories short and current. Update an existing one instead of adding a duplicate. A changed decision replaces the old text. Delete wrong or stale memories. Never keep both.
- After a memory change, say in one line what was saved or changed. Run `serena memories check`.
