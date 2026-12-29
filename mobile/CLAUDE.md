# Mobile

Ludo for Android. The game is played offline, or online with friends (`../docs/ONLINE.md`). Dart package `ludo`, application id `com.harrsh.ludo`.

Read `../docs/LUDO_RULES.md`, `../docs/LUDO_UI_SPEC.md` and `../docs/ONLINE.md` before any plan or code. `tool/` writes the sounds, the app icon, the Play Store images and the rule cases shared with the server (`../docs/engine-cases.json`).

## Always enforced

- Lints: `analysis_options.yaml` (flutter_lints plus stricter rules). Format: `dart format`. Never hand-format.
- After a change, run `dart format .`, `flutter analyze` and `flutter test` in `mobile`.
- After any UI change, run `flutter test tool/screens_test.dart` and look at every picture in `build/screens/`, light and dark (user rule). A new screen or pop-up gets its picture in that file.
- One UI for one kind of thing (user rule): the same widget, the same words for the same action, the same spacing.
- Full gate, 100% line coverage included: `bash ../scripts/check.sh`.
- Run the app on a connected phone only, never on an emulator on this computer (user rule).
- No `package.json` here.

## Structure

- `lib/engine/`: pure Dart. `lib/core/`: what screens share. `lib/features/<screen>/`: one folder per screen.
- Game rules are pure Dart, with no Flutter or UI imports.
- `core/` imports nothing from `features/`, except `core/router.dart`, which opens the screens. Only `main.dart` imports the router, or imports go in a circle.
- One widget or one class per file. A sealed family or a private class of an interface is split with `part`.
- Android draws the app behind the system bars: a new screen uses `AppScreen`, a new sheet `showAppSheet`, which keep clear of them.
- Screens only compose widgets. Rules and state logic never live inside `build`. A piece of UI is a widget class: no method or function returns a widget or a list of widgets, except `build` and builder callbacks.
- One source of truth: colors (`app_colors.dart`), text sizes (`text_styles.dart`), spacing, radii, icon sizes, tap targets and durations (`layout.dart`). Add a value there before a second use.

## Never build these by hand

Before new UI or logic, check this table, then `lib/`.

| Need                                 | Use                                     |
| ------------------------------------ | --------------------------------------- |
| A color in a widget                  | `context.colors`                        |
| A seat or board color                | `core/seat_colors.dart`                 |
| Spacing, corners, icon sizes, motion | `core/layout.dart`                      |
| Text style                           | `core/text_styles.dart`                 |
| A screen address                     | `AppRoute`                              |
| Which screen is on top               | `topScreenProvider`                     |
| The website, the code of a game      | `core/web_address.dart`, `core/online/game_code.dart` |
| A screen with the banner slot        | `AppScreen`                             |
| An outlined field or card            | `outlinedBox`                           |
| Light, shade and the thin lip        | `core/shade.dart`                       |
| A box lit in a seat color            | `SeatColor.litBoxOn`                    |
| The raised edge of a board           | `BoardFrame`                            |
| A bottom sheet                       | `showAppSheet`                          |
| A button, an icon button, a tap area | `MainButton`, `HapticIconButton`, `Tappable` |
| Vibration on a tap                   | `withHaptic`                            |
| A sound                              | `playSound`, `Sound`                    |
| The music before a game              | `menuMusicProvider`, `isGameUnderWay`   |
| An on/off choice that is saved       | `SavedSwitch`, `SwitchNotifier`         |
| Saving that can fail                 | `saveOrTell`                            |
| A server action that can fail        | `runOrTell`                             |
| A message in a snackbar              | `tell`                                  |
| A titled part of a screen, its frame | `Panel`, `panelBox`                     |
| A row of a player or a seat          | `SeatRow`                               |
| A row of a setting                   | `features/settings/setting_row.dart`    |
| Waiting for the server, its spinner  | `WaitingNote`                           |
| The steps of an online game in time  | `TurnQueue`                             |
| The player's name, its limits        | `playerNameProvider`, `NameForm`, `fitName` |
| A field for a person's name          | `NameField`                             |
| The bar with back and a title        | `BackBar`                               |
| A seat's token outside the board     | `SeatToken`                             |
| A token as a pin                     | `PinPainter`, `pinBox`                  |
| What swings to ask for attention     | `features/game/swinging.dart`           |
| The board drawing, its small icon    | `BoardPainter`, `BoardMark`             |
| A die: its throw, drawing and widget | `DieThrow`, `DiePainter`, `DieView`     |
| A place on the board                 | `core/board_places.dart`                |
| Tokens on a square, a tap on them    | `features/game/token_spots.dart`        |
| Words of a turn, a token's place     | `features/game/turn_text.dart`          |
| A finished player's place            | `RankBadge`                             |
| The rules button                     | `HowToPlayButton`, `showHowToPlay`      |
| Words that two screens show          | `core/start_words.dart`, `core/online/online_words.dart`, else a constant of the screen or sheet they name |
| A screen that fits with no scrolling | `AppScreen.fixed`                       |
| Randomness                           | `SecureGameRng`                         |
| A question before leaving or losing  | `askToLeaveGame`, `askToQuit`, `askToStartNew`, `askToConfirm` |
| A way to play on Home, its open game | `GameCard`                              |
| The mark of a bot                    | `BotIcon`                               |
| The saved match, saving it           | `savedMatchProvider`, `saveMatchOrTell` |
| The turn on screen                   | `gameProvider` (`LocalGame`, `OnlineGame`) |
| Bots and step timing                 | `LocalGame`, `core/layout.dart`         |
| The game on screen with its result   | `GameView`                              |
| Picking a color                      | `showColorSheet`, `ColorRow`            |
| A request to the server              | `callApi`, `core/online/online_api.dart` |
| A request with a proof of Google Play | `callApi` with `needsProof`             |
| The online profile                   | `readSession`, `saveSession`            |
| Play Games sign in, deleting profile | `readPlayGamesCode`, `isPlayGamesSignedIn`, `askPlayGamesName`, `signInWithPlayGames`, `deleteProfile` |
| A socket of a game, what it says     | `MatchSocket`, `openSocket`, `ServerMessage` |
| Words for what failed online         | `onlineWords`, `failureWords`, `ApiError` |
| One online game and its actions      | `roomProvider`                          |
| Back in an online game, removing     | `askToLeave`, `askToRemove`             |
| What quitting an online game does    | `onlineQuitWords`                       |
| A person of an online game           | `PersonRow`                             |
| Tests: the server, an open game      | `test/fake_server.dart`                 |
| Tests: the die, tokens, what is said | `test/game_finders.dart`                |
| Moves, captures, places, turns       | `LudoMatch`                             |
| Board numbers and safe squares       | `engine/board.dart`, `SeatColor.cellAt` |

## Naming

- No short or cryptic names anywhere, loop indexes included: `index`, `token`, `seat`, `colors`, not `i`, `t`, `s`, `c`. Same for lambda parameters (`(token) =>`, not `(t) =>`). Also `widgetRef` or `providerRef` (not `ref`). Only `_` for an unused parameter, and Riverpod's own `ref` property inside `ConsumerState` and `Notifier`, stay.
- Names state intent in full words: `UpperCamelCase` types, `lowerCamelCase` members, `snake_case` files named after the one thing they hold.
- Boolean locals and private fields start with `is`, `has`, `can` or `should`. Public named widget parameters follow Flutter and Effective Dart instead (`selected`, `enabled`, `autofocus`).

## Comments and strings

- Text the player reads uses short, everyday words, as people of all ages play (user choice). A round is a "game", not a "match".
- Comment only the why: a user choice, a constraint, a platform quirk. Drop comments that repeat the code.
- A one-line comment is always `//`, also above a declaration.
- `///` only for a doc comment that truly needs several lines.
- Never hard-wrap a comment or a string. Each paragraph is one line.
- Same for `#` comments in YAML and `//` or `<!-- -->` comments in `android/`.

## Code safety

- No `!` on a nullable value. Use a pattern or a local copy.
- After every `await` in a widget, check `mounted` (or `context.mounted`) before `setState`, `ref` or `context`.
- A `State` that keeps something made from a widget value follows every change of it, also one with no animation: online, a step can be missed.
- Dispose every controller, timer, focus node and subscription. No bot timer runs after its screen is closed.
- What `main` awaits before `runApp` must not throw, or the app opens on a blank screen.
- A saved game that cannot be read must not stop the app from opening.
- Addresses live only in `AppRoute`. Never write an address by hand in `lib/`.
- `MainActivity` is exported, so another app can send it anything. From outside, only `/join/` with 6 digits opens a screen (`core/router.dart`), and every other address opens Home.
- go_router throws on an address that cannot be decoded, such as `/join/%FF`. Check one from outside with `isReadable` (`core/broken_link_guard.dart`) first.
- No secrets in code.
- Heavy work stays off the UI isolate. Prefer `const` constructors.

## State and routing (Riverpod, go_router)

- Watch the smallest value. Use `read` in callbacks, `watch` only in `build` and providers.

## Release (Google Play)

- Follow `../docs/release.md`.
- Keys, `android/key.properties` and `.env` never go in git.
- Android only. There is no `ios/` folder.
