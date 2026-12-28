# Build brief

The scope of the game, taken from the co-developer's prompt, and the decisions of this project.

## How to read it

- **Requirements:** what the game does and how it looks, in [LUDO_RULES.md](LUDO_RULES.md) and [LUDO_UI_SPEC.md](LUDO_UI_SPEC.md). Implement every rule and edge case. Do not edit the two specs without the user.
- **Suggestions:** packages, file names, code samples and techniques in the specs and in the co-developer's prompt. They explain the scope. They do not decide anything.
- **Decisions:** architecture, packages and code follow current best practices and industry standards (user choice). Research them in official documentation before deciding, and give the source.

## Scope

- A polished Ludo game for Android phones that works 100% offline.
- 4 seat setups: 1 human + 3 bots, 2 + 2, 3 + 1, and 4 humans on one phone.
- Screens: home, player setup, game, game over.
- A match is saved and can be resumed.
- Bots pick at random among the legal moves.
- A reserved banner ad slot, with no ad SDK yet.
- No online play, no accounts, no Firebase.

This scope is v1.

## v2, later

Online multiplayer, once v1 is settled (user choice). Nothing is built for it now.

## Must hold

- Dice and bot moves are secure and uniform: every face, and every legal move of a bot, has the same chance.
- A tap counts only if the turn state allows it and the active seat is a human. A double tap, or a tap during an animation or a bot turn, changes nothing.
- No bot timer runs after its screen is closed.
- Back during a match asks "Save & Exit".
- The banner slot is on every screen, clear of buttons and dice. No screen overflows on a short or narrow phone.
- The rules are pure Dart with no Flutter imports, and every case of the rules, section 10, has a unit test.

## Suggested structure

The co-developer's proposal. Step 1 confirms or changes it.

- `lib/engine/`: models, secure random, board map, rule engine, bot, JSON of the saved game. Pure Dart.
- `lib/state/`: game controller with the turn state machine, bot delays, input lock, saving.
- `lib/ui/`: board, die and banner slot widgets, and the 4 screens.

## Build order

One step at a time. A step starts when the one before it passes.

1. Research, then propose the structure, the packages and the testing approach, with sources. Map every rule and layout spec to a place. List what in the specs is unclear or weak. The user approves it.
2. The rule engine and its tests.
3. State: turn state machine, bot, saved game.
4. UI.
5. `flutter analyze` and `flutter test` clean, then a short note on how to run the app.

## Decisions so far

- Riverpod and go_router stay (user choice).
- `api/` and `web/` stay, but v1 does not use them (user choice). `api/` is the base for v2.
- Android only.

## To settle in step 1

- The saved game schema of the rules has no match stats, so a resumed match would lose what Game Over shows.
- The blockade check is worded in two ways in the rules. It should cover every shared cell after the start, up to and including the target.
- The prompt puts saving with `shared_preferences` in the engine, which takes no Flutter imports.
- The UI spec has one light palette, while the skeleton has light and dark.
- The offline game needs no `lib/core/api_url.dart`, `INTERNET` permission, network security config or API lines in `scripts/dev.sh`.
- Sound: the UI spec has a "Sound / Haptics" toggle and the rules have a sound hook, but there are no sound files. Ask the user before adding sound.
