# Ludo — Complete System Rules & Game Logic Specification

This document is the single source of truth for an **offline Flutter Ludo app** supporting human pass-and-play and bot seats. The pure Dart game engine must implement every rule, state transition, cryptographic RNG guarantee, and edge case defined below **without any UI dependencies**.

---

## 1. Supported Game Modes & Seat Model

Always initialize exactly **4 seats** arranged clockwise around the board:

```
Red (0) → Green (1) → Yellow (2) → Blue (3) → Red (0) ...
```

Supported offline configurations:
1. **1 Human + 3 Bots**
2. **2 Humans + 2 Bots**
3. **3 Humans + 1 Bot**
4. **4 Humans** (local pass-and-play)

Each `Seat` object stores:
- `index`: `0 | 1 | 2 | 3`
- `color`: `RED | GREEN | YELLOW | BLUE`
- `type`: `HUMAN | BOT`
- `displayName`: e.g. `"Player 1"`, `"Bot 2"`
- `status`: `PLAYING | FINISHED`
- `rank`: `null | 1 | 2 | 3 | 4`
- `tokens`: list of 4 `Token` objects (`tokenIndex`: `0..3`)

**Active turn rule:** Whenever advancing to the next seat, skip every seat whose `status == FINISHED`.

---

## 2. Board Geometry & Coordinate System

Using **relative progress (`stepsFromStart`)** avoids wrap-around bugs and keeps every color's math identical.

### Main Track
- **52 shared main-track cells** indexed `0` through `51` clockwise.
- **5 private home-column cells** per color (`0..4`), unreachable by opponents.
- **1 final Home center** per color (`5`).

### Per-Color Start & Home-Entry Mapping

| Seat | Color | `colorStartIndex` | Last Shared Cell (turns into Home Column after this) |
|---|---|---|---|
| 0 | Red | `0` | `50` |
| 1 | Green | `13` | `11` |
| 2 | Yellow | `26` | `24` |
| 3 | Blue | `39` | `37` |

### Token Progress (`stepsFromStart`)
Every `Token` stores a single integer `stepsFromStart`:
- **`-1`**: In Base (waiting to exit on a roll of `6`).
- **`0..50`**: On the shared main track.
  - Global cell index = `(colorStartIndex + stepsFromStart) % 52`.
- **`51..55`**: Inside the token's private home column (`homeCellIndex = stepsFromStart - 51`).
- **`56`**: Finished in Home center.

### Safe Zones (No Capturing Allowed)
A cell is **safe** if it matches any of the following:
1. All 4 colored start cells: `0`, `13`, `26`, `39`
2. All 4 star cells (8 steps after each start): `8`, `21`, `34`, `47`
3. All Base positions (`stepsFromStart == -1`)
4. All private home-column cells (`stepsFromStart >= 51`)

Multiple tokens—even from different colors—may safely occupy the same safe zone without capturing each other.

---

## 3. Cryptographically Secure Randomness (Dart `dart:math`)

Use **one shared `Random.secure()` instance** for **all** randomness in the game. Never recreate `Random.secure()` inside roll or decision functions, and never use plain `Random()`.

```dart
import 'dart:math';

class SecureGameRng {
  static final Random _rng = Random.secure();

  /// Uniform, unbiased inclusive integer in [min, max]
  static int range(int min, int max) {
    assert(min <= max, 'min must be <= max');
    return min + _rng.nextInt(max - min + 1);
  }

  /// Standard 6-sided die: 1 to 6
  static int rollDice() => range(1, 6);

  /// Randomized bot thinking delay (prevents fixed mechanical cadence)
  static Duration botDelay({int minMs = 400, int maxMs = 1100}) {
    return Duration(milliseconds: range(minMs, maxMs));
  }

  /// Cryptographically uniform random pick from a non-empty list
  static T pickOne<T>(List<T> items) {
    assert(items.isNotEmpty, 'items must not be empty');
    final copy = List<T>.from(items)..shuffle(_rng);
    return copy[range(0, copy.length - 1)];
  }
}
```

Use `SecureGameRng` for:
- All dice rolls (`rollDice()`)
- **All bot move decisions** (`pickOne(legalMoves)`)
- All bot pre-roll and pre-move delays (`botDelay()`)

`nextInt(n)` uses OS hardware entropy (`getrandom` / `/dev/urandom` on Android, `SecRandomCopyBytes` on iOS) with rejection sampling, eliminating modulo bias and predictable patterns.

---

## 4. Dice, Extra Turns & Triple-Six Rule

### Entering the Board
- A token in Base (`stepsFromStart == -1`) can exit **only** when `die == 6`.
- Exiting Base places the token at `stepsFromStart = 0` (its own colored start cell). It does **not** advance 6 extra cells.

### Bonus Roll Triggers
Grant **exactly one** additional roll (do not stack multiple bonus rolls if two triggers happen on the same move) when **any** of these occurs AND the current player has not just finished the game:
1. Rolling a **`6`** (provided it is not the forfeited 3rd consecutive `6`)
2. **Capturing** (cutting) at least one opponent token
3. Bringing a token to exact **Home** (`stepsFromStart == 56`)

### Triple-Six Forfeit Rule (Configurable; Default: ON)
- Maintain `consecutiveSixes` for the active turn (starts at `0` whenever a new seat takes control).
- On a roll of `6`: increment `consecutiveSixes`.
- If `tripleSixForfeitEnabled && consecutiveSixes == 3`:
  - **Forfeit the turn immediately.**
  - Do **not** move any token.
  - Reset `consecutiveSixes = 0`.
  - Show a brief on-screen notice (e.g., `"Three 6s — turn forfeited!"`).
  - Advance to the next `PLAYING` seat.
- On any roll `1..5`: reset `consecutiveSixes = 0`.

---

## 5. Legal Move Validation

Given the active seat and rolled `die` (`1..6`), a token is **legal** if:
1. If `stepsFromStart == -1` (in Base):
   - Legal **only** if `die == 6`.
   - Target `stepsFromStart = 0`.
2. If `0 <= stepsFromStart <= 55`:
   - Legal **only** if `stepsFromStart + die <= 56` (**exact roll required** to enter Home; overshooting `56` is illegal).
   - Target `stepsFromStart = stepsFromStart + die`.
3. If `stepsFromStart == 56`:
   - Already finished; never legal.

### Optional Blockade Rule Check (Configurable; Default: OFF)
When `blockadeRuleEnabled == true`:
- Two or more same-color tokens on the same shared main-track cell (`0..51`) form a **blockade**.
- An opponent token **cannot land on** or **pass through** a cell containing an opponent blockade.
- Check every intermediate cell strictly between `start + 1` and `target` (inclusive of `target`) on the shared main track. If blocked, the move is illegal.
- When `blockadeRuleEnabled == false`, same-color tokens may still stack freely, and opponents may pass over or capture them on unsafe cells.

### Move Count Outcomes
- **0 legal moves:** Show brief status (`"No legal moves"`), wait ~700 ms, reset `consecutiveSixes` if appropriate (a `6` with no legal moves passes the turn so the player cannot get stuck in an infinite loop), and advance to `NEXT_TURN`.
- **1 legal move:**
  - For a `BOT`: select it automatically after `SecureGameRng.botDelay()`.
  - For a `HUMAN`: if `autoMoveSingleToken == true`, move it automatically after ~350 ms; otherwise highlight it and wait for tap.
- **2+ legal moves:**
  - For a `BOT`: pick one uniformly at random using `SecureGameRng.pickOne(legalMoves)`.
  - For a `HUMAN`: highlight all legal tokens and wait for selection. Taps on illegal tokens are ignored.

---

## 6. Capturing (Cutting) & Winning Rules

### Capturing
After a token lands on `targetStepsFromStart`:
1. Only check captures when `0 <= targetStepsFromStart <= 50` (shared main track).
2. Convert to global index: `cell = (colorStartIndex + targetStepsFromStart) % 52`.
3. If `cell` is a **safe zone**, no capture happens.
4. Otherwise, find all opponent tokens (different color) currently at global index `cell`.
5. Send every matched opponent token back to Base (`stepsFromStart = -1`).
6. Set `awardBonusRoll = true` and trigger a brief capture feedback animation/sound hook.
7. Same-color tokens never capture each other.

### Winning & Rankings
- Check if all 4 tokens of the active seat have `stepsFromStart == 56`.
- If yes:
  - Set `seat.status = FINISHED`.
  - Assign the next available rank (`1`, `2`, `3`).
  - **Do not** grant a bonus roll to a newly finished seat.
  - If `endOnFirstPlace == true`: assign remaining seats finished status and go straight to `GAME_OVER`.
  - Else (default): when **3 seats** are `FINISHED`, automatically assign `rank = 4` to the last remaining `PLAYING` seat, mark it `FINISHED`, and transition to `GAME_OVER`.

---

## 7. Explicit Turn State Machine

Enforce a strict finite state machine in the controller/engine to eliminate double-taps, overlapping animations, and bot race conditions:

```
WAITING_FOR_ROLL
   ↓ (human taps dice / bot timer fires)
ROLLING
   ↓ (dice animation finishes)
CHECKING_MOVES
   ├── 3rd consecutive 6 (if enabled) ───────────────→ NEXT_TURN
   ├── 0 legal moves ────────────────────────────────→ NEXT_TURN
   ├── 1 legal move & (bot OR auto-move enabled) ────→ MOVING
   └── else ─────────────────────────────────────────→ WAITING_FOR_TOKEN_SELECTION
                                                            ↓ (valid tap / bot picks)
                                                          MOVING
                                                            ↓ (step animation finishes)
                                                      RESOLVING_LANDING
                                                            ├── all 4 home & game ends → GAME_OVER
                                                            ├── bonus roll earned ─────→ WAITING_FOR_ROLL
                                                            └── otherwise ─────────────→ NEXT_TURN
NEXT_TURN
   ↓ (advance to next PLAYING seat; reset consecutiveSixes)
WAITING_FOR_ROLL
```

**Input guard:** Reject **all** dice taps and token taps unless the state matches `WAITING_FOR_ROLL` (for the active `HUMAN`) or `WAITING_FOR_TOKEN_SELECTION` (for the active `HUMAN`).

---

## 8. Bot Decision Rule — Pure Cryptographic Randomness (Zero Symmetry)

Bots must have **zero heuristic bias, zero fixed priorities, zero personalities, and zero token-index symmetry**. Every legal move available to a bot on its turn must have the **exact same cryptographically random probability** (`1 / N`, where `N` is the number of legal moves).

### Required Implementation
```dart
Move chooseBotMove(List<Move> legalMoves) {
  if (legalMoves.isEmpty) {
    throw StateError('chooseBotMove called with no legal moves');
  }
  if (legalMoves.length == 1) return legalMoves.first;

  // Shuffle with Random.secure() and pick with Random.secure()
  // Every legal move has an exact 1/N chance — no scoring, no ordering bias.
  return SecureGameRng.pickOne(legalMoves);
}
```

### Strict Anti-Symmetry Rules
1. **No scoring weights or rule preferences:** Do **not** hardcode priorities like "always capture first", "always exit Base on 6", or "always advance token 0".
2. **No deterministic ordering:** Shuffle the legal moves list with `Random.secure()` before indexing with `Random.secure()`, so list position (`0, 1, 2, 3`) never influences selection.
3. **No fixed timing rhythm:** Use `SecureGameRng.botDelay(minMs: 400, maxMs: 1100)` before every bot roll and `SecureGameRng.botDelay(minMs: 350, maxMs: 900)` before every bot move so bots never move on a robotic fixed interval.
4. **Independent random rolls:** Every die roll comes directly from `SecureGameRng.rollDice()`.

---

## 9. Offline Persistence Schema

Auto-save the entire match state to local storage (e.g., `shared_preferences` or JSON file) after every completed move and on app lifecycle pause, so players can resume anytime offline:

```json
{
  "schemaVersion": 1,
  "activeSeatIndex": 0,
  "turnState": "WAITING_FOR_ROLL",
  "lastDieValue": null,
  "consecutiveSixes": 0,
  "awardedBonusRoll": false,
  "settings": {
    "tripleSixForfeit": true,
    "autoMoveSingleToken": false,
    "blockadeRule": false,
    "endOnFirstPlace": false
  },
  "seats": [
    {
      "index": 0,
      "color": "RED",
      "type": "HUMAN",
      "displayName": "Player 1",
      "status": "PLAYING",
      "rank": null,
      "tokens": [-1, -1, 0, 14]
    }
  ]
}
```

Include a **"Resume Game"** button on the home screen when a valid saved match exists, and clear the saved match when `GAME_OVER` is dismissed or a new game starts.

---

## 10. Required Edge-Case Unit Tests

The pure Dart game engine must pass unit tests for all of the following:
1. Rolling `1–5` with all 4 tokens in Base yields `0` legal moves and advances to the next seat.
2. Rolling `6` with tokens in Base moves one token to `stepsFromStart = 0` (not `6`) and awards a bonus roll.
3. Exact Home entry: token at `54` can move on `2` (`56`), cannot move on `3..6`.
4. Triple-six forfeit: rolling `6`, `6`, `6` forfeits the 3rd move, resets `consecutiveSixes = 0`, and switches seat.
5. Chained bonus turn cap: rolling `6` and capturing an opponent yields **1** extra roll, not 2.
6. Safe-zone coexistence: Red landing on Green's start cell (`13`) or star cell (`8`, `21`, `34`, `47`) does **not** capture Green.
7. Unsafe capture: Red landing on Green on an unsafe cell sends **all** Green tokens on that cell back to `-1` and awards a bonus roll.
8. Same-color stacking: two Red tokens on the same unsafe cell do not capture each other.
9. Blockade toggle (when ON): opponent cannot land on or jump over 2 same-color tokens on a shared track cell.
10. Skipping finished seats: when seat 1 finishes, turn order goes `0 → 2 → 3 → 0`.
11. Final rank assignment: when 3 seats finish (with `endOnFirstPlace = false`), the 4th seat automatically receives `rank = 4` and state enters `GAME_OVER`.
12. Pure cryptographic randomness check: over 1,000+ calls to `chooseBotMove` with 4 identical legal moves, every token index (`0, 1, 2, 3`) is selected roughly equally (no index bias or deterministic ordering), and over 1,200+ calls to `rollDice()`, every face `1..6` appears within normal uniform variance.
