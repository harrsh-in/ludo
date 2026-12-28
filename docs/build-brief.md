# Build brief

The scope of the game, taken from the co-developer's prompt, and the decisions of this project.

## How to read it

- **Requirements:** what the game does and how it looks, in [LUDO_RULES.md](LUDO_RULES.md) and [LUDO_UI_SPEC.md](LUDO_UI_SPEC.md). Implement every rule and edge case. Do not edit the two specs without the user.
- **Suggestions:** packages, file names, code samples and techniques in the specs and in the co-developer's prompt. They explain the scope. They do not decide anything.
- **Decisions:** architecture, packages and code follow current best practices and industry standards (user choice). Research them in official documentation before deciding, and give the source.

## Scope

- A polished Ludo game for Android phones that works 100% offline.
- 4 seat setups: 1 human + 3 bots, 2 + 2, 3 + 1, and 4 humans on one phone.
- Screens: home, player setup, game, game over, settings.
- A match is saved and can be resumed.
- Bots pick at random among the legal moves.
- A reserved banner ad slot, with no ad SDK yet.
- No online play, no accounts, no Firebase.

This scope is v1.

## v2

Online multiplayer next to the offline game, being built (user choice). See [ONLINE.md](ONLINE.md).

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

Done: setup, the name on first start, Home and New Game.

1. Done: the rule engine and its tests.
2. Done: turn state machine, bot, saved game, the Resume Match card.
3. Done: the Game and Game Over screens, with the die and token animations over the step lengths of the match state.
4. Done: `flutter analyze` and `flutter test` clean, and how to run the app is in the README.

Next: the release on Google Play ([release.md](release.md)).

## Decisions so far

- Riverpod and go_router stay (user choice).
- `api/` and `web/` stay, though v1 does not use them (user choice). `api/` is the server of v2.
- Android only.
- Layout of `mobile/lib/`: `engine/` for the pure Dart rules, `core/` for what screens share, `features/<screen>/` for each screen, with the state of the match in `features/game/`.
- The first start asks for the player's name. It is saved on the phone and changed only in Settings (user choice).
- Settings, opened from Home, holds the name, the theme (Phone, Light or Dark, Phone at first), sound, vibration and the privacy policy (user choice).
- The banner slot keeps the text "Ad Space" in the released app (user choice).
- Colors around the board: the light and dark palette of `nudge` (user choice).
- Rich game look on all screens and pop-ups: the Baloo 2 font and a framed board, with flat buttons, cards and pins: no glass shine or heavy shadows, only a soft one under the die (user choice).
- The Game screen follows the layout of Ludo King: a full width framed board, a small die in the corner of the player to play, pin tokens. All drawn by us, with no artwork of another game (user choice).
- The die rolls in its corner box, never onto the board, and at rest shows only its top face (user choice).
- Text in the game uses simple words, for players of all ages (user choice).
- Sound and vibration are two switches in Settings, with no button for them on any top bar (user choice).
- The sounds are our own, written by `mobile/tool/make_sounds.dart`, except the die's roll (user choice).
- The die's roll (`mobile/assets/sounds/roll.wav`) is a real recording (user choice): 3.17 s to 3.73 s of `freesound_community-diceeee-99427.mp3` from Pixabay, then a copy of one of its knocks as the landing, 0.79 s in all, mono 22050 Hz. The game plays it faster or slower to fit each throw. [Pixabay Content License](https://pixabay.com/en/service/license/): use in an app is allowed, sharing the sound on its own is not.
- A tune loops before a game and stops at the first die roll; no music in Settings (user choice). The rule is in `LUDO_UI_SPEC.md`, under Sounds.
- The tune (`mobile/assets/sounds/music.wav`) is `ncone-gentle-melody-loop-643935.mp3` from Pixabay, same license. It is a 16 bit 44.1 kHz stereo WAV with the silence cut off both ends, as an MP3 leaves a gap in every loop.
- Home has one **Play Now** button. The Bot switches on New Game decide the mode (user choice).
- No player has a color until they pick one, on New Game (user choice). Bot names are Kabir, Rohan, Kiara and Navya, in a random order (user choice).
- One fixed set of standard Ludo rules for everyone, with no settings (user choice).
- A rule that is unclear follows the common Ludo rules, looked up and not asked (user choice).
- A random player rolls first. A match ends only when one player is left (user choice).
- The engine counts captures and sixes per player, and the saved game keeps them (user choice).
