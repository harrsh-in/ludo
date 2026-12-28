# Mobile

Ludo for Android, 100% offline. Dart package `ludo`, application id `com.harrsh.ludo`.

Read `../docs/build-brief.md`, `../docs/LUDO_RULES.md` and `../docs/LUDO_UI_SPEC.md` before any plan or code. Built so far: the name on first start, Home, New Game, the rule engine, and the match state with bots, the saved game and the Resume Match card. The Game screen shows the match in words until the board is built.

## Always enforced

- Lints: `analysis_options.yaml` (flutter_lints plus stricter rules). Format: `dart format`. Never hand-format.
- After a change, run `dart format .`, `flutter analyze` and `flutter test` in `mobile`.
- Full gate, 100% line coverage included: `bash ../scripts/check.sh`.
- Run the app on a connected phone only, never on an emulator on this computer (user rule).
- No `package.json` here.

## Structure

- `lib/engine/`: pure Dart. `lib/core/`: what screens share. `lib/features/<screen>/`: one folder per screen.
- Game rules are pure Dart, with no Flutter or UI imports.
- One widget or one class per file.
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
| A screen with the banner slot        | `AppScreen`                             |
| An outlined field or card            | `outlinedBox`                           |
| A bottom sheet                       | `showAppSheet`                          |
| A button, an icon button, a tap area | `MainButton`, `HapticIconButton`, `Tappable` |
| Vibration on a tap                   | `withHaptic`                            |
| Saving that can fail                 | `saveOrTell`                            |
| The player's name                    | `playerNameProvider`, `NameForm`        |
| A field for a person's name          | `NameField`                             |
| The bar with back and a title        | `BackBar`                               |
| A seat's token, the small board icon | `SeatToken`, `BoardMark`                |
| Randomness                           | `SecureGameRng`                         |
| A question before leaving or losing  | `askToConfirm`                          |
| The saved match, saving it           | `savedMatchProvider`, `saveMatchOrTell` |
| The turn, bots and step timing       | `gameProvider`, `core/layout.dart`      |
| Moves, captures, places, turns       | `LudoMatch`                             |
| Board numbers and safe squares       | `engine/board.dart`, `SeatColor.cellAt` |

## Naming

- No short or cryptic names anywhere, loop indexes included: `index`, `token`, `seat`, `colors`, not `i`, `t`, `s`, `c`. Same for lambda parameters (`(token) =>`, not `(t) =>`). Also `widgetRef` or `providerRef` (not `ref`). Only `_` for an unused parameter, and Riverpod's own `ref` property inside `ConsumerState` and `Notifier`, stay.
- Names state intent in full words: `UpperCamelCase` types, `lowerCamelCase` members, `snake_case` files named after the one thing they hold.
- Boolean locals and private fields start with `is`, `has`, `can` or `should`. Public named widget parameters follow Flutter and Effective Dart instead (`selected`, `enabled`, `autofocus`).

## Comments and strings

- Comment only the why: a user choice, a constraint, a platform quirk. Drop comments that repeat the code.
- A one-line comment is always `//`, also above a declaration.
- `///` only for a doc comment that truly needs several lines.
- Never hard-wrap a comment or a string. Each paragraph is one line.
- Same for `#` comments in YAML and `//` or `<!-- -->` comments in `android/`.

## Code safety

- No `!` on a nullable value. Use a pattern or a local copy.
- After every `await` in a widget, check `mounted` (or `context.mounted`) before `setState`, `ref` or `context`.
- Dispose every controller, timer, focus node and subscription.
- What `main` awaits before `runApp` must not throw, or the app opens on a blank screen.
- A saved game that cannot be read must not stop the app from opening.
- Addresses live only in `AppRoute`. Never write an address by hand in `lib/`.
- `MainActivity` is exported, so another app can send it anything. Deep links stay off in the manifest.
- No secrets in code.
- Heavy work stays off the UI isolate. Prefer `const` constructors.

## State and routing (Riverpod, go_router)

- Watch the smallest value. Use `read` in callbacks, `watch` only in `build` and providers.

## Release (Google Play)

- Follow `../docs/release.md`.
- Keys, `android/key.properties` and `.env` never go in git.
- Android only. There is no `ios/` folder.
