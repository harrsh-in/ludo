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

When several reasons apply, the first in this order wins: `game_over`, `not_playing`, `not_your_turn`, `wrong_phase`, `illegal_move`.

`test/examples/GR1-six-enters.json` is a complete example.

### Transitions

Engines must produce these exact values, so both agree field by field.

- An accepted roll or move sets the seat's `missed` to 0. An `expire` adds 1 and passes the turn, in either phase. When it brings `missed` to 5 the seat quits instead.
- `leave` is accepted from any `playing` seat in any phase, on its turn or not. A quit sets `status` to `quit`, empties `tokens`, keeps `missed` and appends the seat to `quitOrder`. On the quitter's own turn the turn passes, losing any extra roll. Otherwise `turn`, `phase`, `die` and `sixes` stay as they were.
- A six adds 1 to `sixes`. Any other roll sets it to 0. A third six passes the turn without a move phase.
- After a roll with at least one legal move, `phase` is `move` and `die` holds the roll. With none, a six leaves `phase` at `roll` for the same seat with `die` 0, and any other roll passes the turn.
- After a move, a six gives the same seat another roll (`phase` `roll`, `die` 0, `sixes` kept). Otherwise the turn passes. A move that takes the seat's last token home finishes the seat and always passes the turn.
- Passing the turn sets `phase` to `roll`, `die` and `sixes` to 0, and `turn` to the next seat clockwise whose `status` is `playing`.
- A seat finishes when all four tokens are at 56: `status` becomes `finished` and it joins `finishOrder`.
- The game ends when at most one seat is still `playing` or no human is still `playing`, checked after every finish and every quit. Then `phase` is `ended`, `die` and `sixes` are 0, `turn` keeps its value, and `legal` is empty. `places` lists `finishOrder`, then the seats still playing by the sum of their token positions, higher first and ties to the lower seat, then `quitOrder` reversed.
- Captures and blocks compare board squares, so they apply only to positions 0–50 and never on a start or star square. Positions 51–56 are never on a shared square.

## Bot fixtures

Bot choice rules B1–B7 are in [docs/product/rules.md](../../docs/product/rules.md). Bot fixtures live in `bots/`, one per file named `<id>.json`, in the format of `schema/bot.schema.json`. They replay a recorded die sequence: each step rolls its `die` for the seat whose turn it is, then expects the bot's `best` and `good` token sets for that seat, both ascending. When the roll leaves no move phase both sets are empty. Otherwise the runner moves the first `best` token and goes on. A bot decides from the state alone, which holds only the current die.

| Field | Meaning |
|---|---|
| `rulesVersion`, `id`, `tests`, `description`, `state` | As in rule fixtures. `rules` names B rule IDs. |
| `steps` | Each `{"die":d,"best":[...],"good":[...]}`. |

### Scoring

Engines must compute the same integer score for each legal move of the seat to move. Apply the move with the rules engine and compare the seats before and after.

| Term | Points |
|---|---|
| The move captures an opponent token | +50 |
| The moved token reaches home (56) | +40 |
| The moved token leaves the yard | +25 |
| The moved token ends on a start or star square or at 51–55 | +5 |
| The moved token is sent back to the yard (B1) | −100 |
| Each own token threatened after the move | −(20 + position ÷ 2, rounded down) |
| The moved token's position before the move, 0 when in the yard | + position ÷ 10, rounded down |

A token is threatened when it is at 0–50, alone on its board square, the square is neither a start nor a star square, and a token of another `playing` seat stands 1–6 squares behind it on the track and can move that far without passing its own position 50.

`best` holds the moves with the top score. `good` holds `best` plus every other move within 8 points of it, except moves that score the B1 penalty unless every move does, and except moves without a capture when a `best` move captures.

To choose, a bot draws a number in [0, 1). Below 0.15, and when `good` is larger than `best`, it plays a random move from `good` outside `best`. Otherwise it plays a random move from `best`.

## Commands

`pnpm test` here checks the geometry, the schema, the rules version, file names, unique ids, canonical order, acceptance case IDs and rule IDs for every fixture, and that every rule R1–R9, Q1–Q6 and B1–B7 has a fixture. It checks bot fixtures the same way.
