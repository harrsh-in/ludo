# Project decisions

- One fixed set of standard Ludo rules for everyone: no rule settings in the app (user choice).
- An unclear or missing game rule follows the common Ludo rules: look it up and decide. Decide technical points too. Never offer rule or technical options, ask only about other product choices (user choice).
- A random player rolls first. A match ends only when one player is left, with no end-on-1st-place option (user choice).
- Captures and sixes are counted per player for Game Over, and belong in the saved game (user choice).
- v1 is 100% offline, with no accounts. v2, after v1 is settled, is online multiplayer (user choice). Build nothing for v2 now.
- Android only.
- The first start asks for the player's name: the profile, kept only on the phone, can be changed from Home (user choice).
- The Sound / Haptics button switches vibration until there are sound files (user choice).
- Home has one Play Now button, no mode cards. New Game decides the mode with a Bot switch per player; the profile player is always human (user choice).
- No color is preset for anyone. Each person picks on New Game, bots take the rest and have random English names (user choice).
- Architecture, packages and code follow best practices and industry standards, after research (user choice). The co-developer's prompt only explains the scope.
- The skeleton was copied from `../nudge`, a habit app of the user. Server or app features that are needed again can be copied from there.
- `api/` and `web/` stay, though v1 does not use them (user choice).
- App name `Ludo`. Application id, namespace and Kotlin package are `com.harrsh.ludo`. Every technical name is `ludo`.
- Docker, folders, packages and the ESLint plugin use lowercase words joined by hyphens. Docker volumes and networks get an explicit `name:`.
- No short or cryptic names in code.
- Docs and memories hold only the current state, with no history.
- One README, at the root.
