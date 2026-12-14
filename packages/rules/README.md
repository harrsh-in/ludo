# Ludo rule fixtures

Shared, versioned JSON fixtures that the TypeScript engine (`apps/server`) and the Dart engine (`apps/mobile`) must both pass. Rules are in [docs/product/rules.md](../../docs/product/rules.md). Fixtures are data only: integers and strings, no floats, timestamps or random seeds. Timing stays outside the pure rules; a missed window appears only as an `expire` command.

## Rules version

`rules.json` holds `rulesVersion` and the board geometry. Every fixture names the same `rulesVersion`. After the first release, any change to a rule, the geometry or the fixture set bumps the version. Both engines must pass the same version before any release.

## Board geometry

- Seats 0–3 have colours red, green, yellow and blue, in clockwise turn order.
- The shared track has 52 squares numbered 0–51 clockwise. Start squares are 0, 13, 26 and 39 for seats 0–3. Star squares are 8, 21, 34 and 47, eight squares past each start.
- A token's position is its own progress, not a board square:
  - `-1`: in the yard.
  - `0`–`50`: on the track. The board square is `(startSquares[seat] + position) % 52`. Position 0 is the start square.
  - `51`–`55`: the five squares of its home column.
  - `56`: home.

## Fixture file

One fixture per file in `fixtures/`, named `<id>.json`. The id starts with the acceptance case, for example `GR3-capture-single`. `schema/fixture.schema.json` is the exact format.

| Field | Meaning |
|---|---|
| `rulesVersion` | Must equal `rules.json`. |
| `id` | Same as the file name. Unique. |
| `rules` | Rule IDs covered, such as `R3` or `Q2`. |
| `tests` | Acceptance case IDs covered, such as `GR3`. Each must exist in docs/testing/acceptance.md. |
| `description` | One sentence on the situation and the result. |
| `state` | Initial state. |
| `steps` | Commands applied in order, each with its expected result. |

### State

| Field | Meaning |
|---|---|
| `turn` | Seat whose turn it is. |
| `phase` | `roll`, `move` or `ended`. |
| `die` | Die waiting to be moved, or `0` when none. |
| `sixes` | Sixes rolled in a row this turn, 0–2. |
| `seats` | Four seats, each with `kind` (`human` or `bot`), `status` (`playing`, `finished` or `quit`), `missed` (missed chances in a row) and `tokens` (four positions; empty once the seat has quit). |
| `finishOrder` | Seats in the order they got all tokens home. |
| `quitOrder` | Seats in the order they quit. |
| `places` | Final ranking, filled only when `phase` is `ended`. |

### Commands

| Command | Meaning |
|---|---|
| `{"type":"roll","seat":s,"die":d}` | Roll with an injected die 1–6. |
| `{"type":"move","seat":s,"token":t}` | Move token 0–3 by the current die. |
| `{"type":"expire","seat":s}` | The seat's current roll or move window ran out. |
| `{"type":"leave","seat":s}` | The seat confirmed Leave. |

### Expected result

Each step expects either the full resulting `state` with the `legal` actions that follow it, or a `reject` reason with the state unchanged. Reasons: `not_your_turn`, `wrong_phase`, `illegal_move`, `not_playing`, `game_over`.

Legal actions are `{"type":"roll","seat":s}` or `{"type":"move","seat":s,"token":t}`. They are listed in canonical order: by seat, then roll before move, then by token. Engines compare states and legal actions by value.

`test/examples/GR1-six-enters.json` is a complete example.

## Commands

`pnpm test` here checks the geometry, the schema, the rules version, file names, unique ids, canonical order and acceptance case IDs for every fixture.
