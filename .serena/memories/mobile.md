# Technical decisions of the app

- Riverpod for state and go_router for routing (user choice).
- 100% line coverage of `mobile/lib`, checked by `scripts/check.sh`. Code that never runs in a test is marked with `coverage:ignore`.
- Tests on a device run on a connected phone only, never on a simulator or emulator on this computer (user rule).
- Android backup and device transfer are off.
