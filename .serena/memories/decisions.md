# Project decisions

- v1 is 100% offline, with no accounts. v2, after v1 is settled, is online multiplayer (user choice). Build nothing for v2 now.
- Android only.
- Architecture, packages and code follow best practices and industry standards, after research (user choice). The co-developer's prompt only explains the scope.
- The skeleton was copied from `../nudge`, a habit app of the user. Server or app features that are needed again can be copied from there.
- `api/` and `web/` stay, though v1 does not use them (user choice).
- App name `Ludo`. Application id, namespace and Kotlin package are `com.harrsh.ludo`. Every technical name is `ludo`.
- Docker, folders, packages and the ESLint plugin use lowercase words joined by hyphens. Docker volumes and networks get an explicit `name:`.
- No short or cryptic names in code.
- Docs and memories hold only the current state, with no history.
- One README, at the root.
