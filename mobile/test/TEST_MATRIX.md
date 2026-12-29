# Test matrix

Expected values come from `docs/LUDO_RULES.md`, `docs/LUDO_UI_SPEC.md` and `docs/ONLINE.md`. A new rule or screen gets its row here. Files are in `mobile/test/` unless the path says other.

| Area | Cases | Tests |
| --- | --- | --- |
| Board | every color x steps -1..56, safe squares, private home columns | `rules_state_space_test`, `board_test` |
| Moves | color x steps x die, 0 to 4 legal moves, exact Home, overshoot | `rules_state_space_test` |
| Capture | color pairs x shared squares, stacks, several colors, passing, safe squares | `rules_state_space_test`, `ludo_match_test` |
| Extra roll | 6, cut, Home, mixes, none for the finishing move | `rules_state_space_test`, `ludo_match_test` |
| Sixes | every run of five rolls, third 6 with a cut on offer | `rules_state_space_test` |
| Turns and places | every set of finished seats, all 24 finishing orders, rematch | `rules_state_space_test`, `ludo_match_test` |
| Invariants | 100 seeded games: tokens, places, turn, save and load | `rules_state_space_test` |
| Saved form | fields of rules section 9, impossible saves | `ludo_match_test` |
| Chance | die and picks are fair, one `Random.secure()`, engine without Flutter | `secure_rng_test`, `code_rules_test` |
| Turn states | step times, 1 to 4 people, whole games, holds, saved rolls | `full_game_test`, `game_provider_test` |
| Input guard | every phase x seat kind x die and token tap | `input_abuse_test` |
| Quick taps | twice on each button, two buttons at once, Back twice | `input_abuse_test` |
| Back and hidden app | every phase, under a question | `input_abuse_test`, `game_screen_test` |
| Saving | first roll, no move, three 6s, restart, broken or failing storage | `game_screen_test`, `home_test` |
| Game screen | highlights, taps on and off pins, die corner, sizes, Game Over | `game_screen_test`, `token_spots_test` |
| Screens and words | questions, colors, font, banner gap, Home cards, sizes, themes, long names | `ui_spec_test` |
| New game | every mix of people, colors and bot names, name length | `new_game_test`, `new_game_screen_test` |
| First start and settings | name, theme, switches, privacy, profile | `welcome_test`, `settings_test` |
| Sound and vibration | each sound, music per screen, one vibration a tap | `game_screen_test`, `menu_music_test`, `online_game_test`, `settings_test` |
| Die | resting angles, every from and to face, floor, never turns back | `die_throw_test` |
| Status words | pill, screen reader line, token places | `turn_text_test`, `status_pill_test` |
| Links | only `/join/` with 6 digits, first start, open app | `join_link_test` |
| Online app | entry, lobby, game, late steps, close codes, error words | `online_*_test`, `ui_spec_test`, `play_games_test`, `play_integrity_test` |
| Online server | 20 seconds, host, away, removal, limits, clean up | `api/src/**/*.test.ts` |
| Same rules in app and server | cases in `docs/engine-cases.json`, every color | `engine_cases_test`, `api/src/engine/ludo-match.test.ts` |

## Not automated

- Real sound and vibration, and how the die and board look (`flutter test tool/screens_test.dart` gives pictures).
- Google Play Games, Play Integrity, a real network, Android killing the app, a screen reader on a phone.
- Tests on a device: need a connected phone.
