# Technical decisions of the app

- Riverpod for state and go_router for routing (user choice).
- 100% line coverage of `mobile/lib`, checked by `scripts/check.sh`. Code that never runs in a test is marked with `coverage:ignore`.
- Tests on a device run on a connected phone only, never on a simulator or emulator on this computer (user rule).
- Android backup and device transfer are off.
- Sounds play through `flutter_soloud` (WAV only, so its Xiph codecs are left out). The WAV files come from `mobile/tool/make_sounds.dart`, except `roll.wav`, a recording, and `music.wav`, the looping tune, which is WAV because MP3 padding leaves a gap in a loop.
- `cupertino_icons` is a dependency only because `cupertino_ui`, under `material_ui`, names its font without bringing it.
- A roll or move is decided and saved when it starts, and shown when its step time ends, so closing the app never gives a new roll.
- Step lengths live in the match state, not in widgets: animations fill them, and a missed animation callback cannot freeze a match.
