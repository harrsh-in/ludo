# Ludo — Minimal Classic Indian UI & UX Specification

This document defines the complete visual design, screen flow, responsive layout, 3D tumbling dice animation, and reserved banner ad slot for the offline Flutter Ludo app. It pairs directly with **`LUDO_RULES.md`**.

---

## 1. Design Principles

1. **Classic Indian Cardboard Board First:** The 15×15 board looks like the nostalgic white Ludo board every Indian grew up with—crisp white track squares, bold primary Red/Green/Yellow/Blue yards, thin dark borders, and classic star icons on safe cells. No neon, no clutter, no heavy gradients.
2. **Minimal Surrounding Chrome:** Keep headers, chips, and buttons calm, flat, and lightweight so the board and the shared dice are the undisputed focal points.
3. **One Shared 3D Dice at the Bottom:** Instead of 4 tiny dice tucked in corners, place **one large common 3D tumbling die** centered below the board, framed/highlighted in the active player's color.
4. **Always-On Bottom Banner Ad Safety:** Reserve a dedicated, isolated banner slot pinned to the very bottom edge of the screen with clean spacing (`>= 12dp`) separating it from the dice tap zone to prevent accidental taps.

---

## 2. Visual System & Color Tokens

The screens around the board (backgrounds, cards, text, outlines, accent) use the light and dark palette of `mobile/lib/core/app_colors.dart`, the same as the user's app `nudge`. It replaces `appBackground`, `textPrimary` and `textSecondary` below, and the banner colors of section 6. The board, the tokens and the seat colors look the same in both themes.

| Token | Value | Usage |
|---|---|---|
| `boardSurface` | `#FFFFFF` | Main track cells and outer board frame |
| `boardBorder` | `#2B2B2B` | Crisp thin grid lines (`1.0–1.5dp`) and yard frames |
| `appBackground` | `#F6F7F9` | Clean neutral off-white screen backdrop behind the board |
| `textPrimary` | `#1A1D21` | Player names, headings, primary labels |
| `textSecondary` | `#5F6672` | Bot tags, subtle subtitles, inactive player names |
| `seatRed` | `#DC2626` | Red yard, start tile, home column, tokens, active border |
| `seatGreen` | `#16A34A` | Green yard, start tile, home column, tokens, active border |
| `seatYellow` | `#EAB308` | Yellow yard, start tile, home column, tokens, active border |
| `seatBlue` | `#2563EB` | Blue yard, start tile, home column, tokens, active border |
| `safeStarColor` | `#4B5563` | Crisp 5-point star inside non-start safe cells (`8, 21, 34, 47`) |
| `diceFace` | `#FFFFFF` | 3D die cube face with subtle bevel border (`#D1D5DB`) |
| `dicePip` | `#1F2937` | High-contrast dark pips (`#DC2626` optional for face `1`) |
| `adSlotBg` | `#ECEEF2` | Neutral placeholder strip for future always-on banner ad |

*Note on Yellow readability:* When rendering text on Yellow surfaces (or highlighting Yellow's active chip), use dark text (`#1A1D21`) rather than white text so contrast stays crisp.

---

## 3. Navigation & Screen Flow

```
First start: Name Screen ──[Save name]──→ Home Screen (later starts open Home directly)

Home Screen
  ├── [Resume Match] (only visible if saved game exists) ──→ Game Board Screen
  └── [Play Now] ─────────────────────────────────────────→ New Game Screen
                                                                  ↓ [Start Game]
                                                            Game Board Screen
                                                                  ↓ [All ranked / 1st wins]
                                                            Game Over Screen
                                                              ├── [Play Again] ──→ Game Board Screen (same names, colors & bots)
                                                              └── [Home] ────────→ Home Screen
```

---

## 4. Screen-by-Screen Specification

### Screen 0: Name Screen (first start only)
The player's name is the profile on this phone. It is saved on the phone and used in every later session.
- Small classic icon, the question `"What is your name?"`, one name field (max `14` characters, blank cannot be saved) and a **Save name** button.
- **Bottom Banner Ad Slot**.

### Screen 1: Home Screen
Minimal, centered, fast launch (fits comfortably on a single phone screen with zero scrolling):
- **Top bar:** Clean row with small icon buttons on the right:
  - Sound / Haptics toggle
  - How to Play (opens a short bottom sheet summarizing core rules)
- **App title & small classic icon** in the upper-middle area (no giant busy hero banner).
- **Player name** under the title. A tap opens a bottom sheet to change it.
- **Resume Match card** *(conditional)*: Shown only when a valid unfinished game exists in local storage. Displays active mode (e.g., `"2P + 2 Bots • Turn: Green"`), a **Resume** primary button, and a subtle discard (`×`) option.
- **Play Now** button. No mode cards: the New Game screen decides who plays.
- **Bottom Banner Ad Slot** (`50–60dp` reserved height inside bottom `SafeArea`).

### Screen 2: New Game Screen
- **Top bar:** Back button + screen title (`"New Game"`).
- **4 player rows.** The first is the profile player: always human, no switch. The other three start as bots and have a **Bot** switch, so any of the 4 modes can be set.
  - Left: token dot. No color is chosen in advance. A human taps the dot and picks a color in a bottom sheet. A color of another player is dimmed and shows that player's name. A tap on their own color clears it. The color name is written under the player's name.
  - Human: name field. The first is filled with the profile name (a change here is for this game only), the others with `"Player 2"`, `"Player 3"`, `"Player 4"`. Max length `14`, blank falls back to the default. A tap selects the whole name.
  - Bot: disabled row with a random English name and a robot icon. Bots take the leftover colors once every human has picked.
- **Collapsible "House Rules" accordion** (built with the rule engine; collapsed by default to keep the screen minimal):
  - Triple-6 forfeit (`ON`)
  - Auto-move single legal token (`OFF`)
  - Blockade rule (`OFF`)
  - End game on 1st place (`OFF` — full 1st–4th rankings)
- **Sticky Start Game button** above the reserved bottom banner ad slot, disabled until every human has a color.
- **Bottom Banner Ad Slot** (`50–60dp` reserved height).

### Screen 3: Game Board Screen (Vertical Layout Budget)
Designed strictly for portrait phones so **every element is visible at once with zero scrolling**:

```
┌──────────────────────────────────────┐
│  ←   [Turn Badge]   🔊   ⓘ           │  Compact Top Bar (~48dp)
├──────────────────────────────────────┤
│  [Red Chip]            [Green Chip]  │  Upper 2 Player Chips (~52dp)
├──────────────────────────────────────┤
│                                      │
│                                      │
│        Classic 15 × 15 White         │  Square Ludo Board (width = screenW - 16dp)
│             Ludo Board               │  4 yards + 52 white cells + 4 home cols + center
│                                      │
│                                      │
├──────────────────────────────────────┤
│  [Blue Chip]          [Yellow Chip]  │  Lower 2 Player Chips (~52dp)
├──────────────────────────────────────┤
│                                      │
│      [  Common 3D Dice Tray  ]       │  Shared 3D Tumbling Dice Zone (~96–112dp)
│        (tinted active color)         │  Tap anywhere inside tray to roll
│                                      │
├──────────────────────────────────────┤  12–16dp clear buffer (anti-mis-tap gap)
│        Reserved Banner Ad Slot       │  Always-on bottom banner (~50–60dp) + SafeArea
└──────────────────────────────────────┘
```

#### Board Geometry Details (Classic Indian White 15×15 Grid)
- **Four `6×6` corner yards:**
  - Top-Left: **Red** (seat 0)
  - Top-Right: **Green** (seat 1)
  - Bottom-Right: **Yellow** (seat 2)
  - Bottom-Left: **Blue** (seat 3)
  - Inside each yard: clean white inner square housing 4 circular token wells in that seat's color.
- **Cross arms (`3` cells wide):** Crisp **white** cells (`#FFFFFF`) with thin dark borders (`#2B2B2B`).
- **Colored start cells:** First cell exiting each yard filled in that seat's color with a white star icon.
- **Safe star cells (`8, 21, 34, 47`):** White cell with a crisp dark-grey star icon.
- **Private home columns:** 5 solid-colored cells leading toward the center triangle for each seat.
- **Center Home (`3×3`):** Split cleanly into 4 diagonal colored triangles pointing inward. Small arrow indicators at the entry to each color's home column.

#### Player Chips (Above & Below Board)
- Placed right outside their corresponding corner yard (Red top-left, Green top-right, Blue bottom-left, Yellow bottom-right).
- **Contents:** Color dot, player name (or `Bot`), and 4 tiny progress dots filling up as tokens reach Home (`56`).
- **Active seat indicator:** Solid colored border (`2dp`) + subtle soft tinted background. Inactive seats fade gently (`opacity: 0.65`).
- **Finished seat indicator:** Displays a compact rank badge (`1st`, `2nd`, `3rd`).

#### Tokens & Interaction Feedback
- Classic circular glossy/flat game-piece tokens with a thin white inner ring and dark outer stroke so they pop sharply against white and colored squares alike.
- **Legal-to-move highlight:** Animated pulsing outer ring (and slight scale bump) on every legal token while in `WAITING_FOR_TOKEN_SELECTION`.
- **Overlapping tokens:** When 2+ tokens occupy the same square, automatically scale them down (`~60–70%`) and arrange them in a tight non-overlapping offset grid inside the cell so every color remains visible and tappable.
- **Floating Status Pill:** Small non-blocking pill centered lightly over the middle of the board for ~1.1 seconds for key events:
  - `"No legal moves"`
  - `"Bonus roll!"`
  - `"Captured!"`
  - `"Three 6s — turn forfeited!"`
  - `"Bot is rolling..."` (subtle)

#### Common 3D Tumbling Dice Tray
- Centered below the lower player chips, inside a rounded horizontal pill/card tinted lightly with the **active seat's color**.
- Shows the **3D animated cube** (`~64–72dp` size) + a short single-line prompt next to it:
  - Human turn ready: `"Tap to roll"` (e.g., `"Player 1 • Tap to roll"`)
  - Bot turn: `"Bot 2 rolling..."` (tap disabled)
  - Waiting for piece tap: `"Choose a token"` (dice locked)
  - Rolling: `"Rolling..."` (dice locked)

### Screen 4: Game Over / Podium Screen
Minimal celebratory summary card:
- **Title:** `"Game Over"` with a clean trophy icon for 1st place.
- **Ranked list (1st → 4th):** Seat color dot, player/bot name, rank badge (`1st`, `2nd`, `3rd`, `4th`), and optional lightweight stat chip (e.g., captures, sixes rolled).
- **Actions:**
  - Primary button: **`Play Again`** (restarts immediately with the same mode, names, and house rules)
  - Secondary button: **`Home`** (returns to Home screen and clears saved match)
- **Bottom Banner Ad Slot** (`50–60dp` reserved height).

---

## 5. Pure Flutter 3D Tumbling Dice Specification

Build a **real 6-sided 3D cube** using pure Flutter `Transform` + `Matrix4` with perspective (`setEntry(3, 2, 0.001)`) — **zero external animation packages required**.

### Animation Behavior
1. **Truth first:** Before starting the animation, call `SecureGameRng.rollDice()` to obtain the exact `targetValue` (`1..6`).
2. **Smooth start from previous face:** Start rotation from the cube's **previous resting angle** (`lastValue`).
3. **Random multi-axis spin path (all 6 faces visible):** Using `Random.secure()`, add:
   - `2` to `4` full `360°` rotations on **X** (random sign `+` or `-`)
   - `2` to `4` full `360°` rotations on **Y** (random sign `+` or `-`)
   - `1` to `2` full `360°` rotations on **Z** (random sign `+` or `-`)
   - Plus the exact final `(targetX, targetY, 0)` orientation required to bring `targetValue` flat to the front.
4. **Duration & Strictly Non-Overshooting Curve:** `1.0` to `1.6` seconds (randomized via `SecureGameRng.range(1000, 1600)` ms) using a **strictly monotonic decelerating curve** (`Curves.easeOutCubic` or `Curves.easeOutQuart`). **Never** use overshooting/elastic curves (like `Curves.easeOutBack` or `Curves.elasticOut`) on rotation angles, and **never** cycle random 2D faces.
5. **Clean Final Approach (No Target-Face Flicker):** Ensure the final quarter-turn rotates continuously from an adjacent face directly into `targetValue` and locks flush on the front. The winning face must **never** flash briefly as the second-to-last face and then reappear as the final result.
6. **Depth Sorting (Painter's Algorithm):** Compute each face's transformed Z coordinate from the current `Matrix4` and render faces back-to-front so back faces never bleed through front faces.
7. **Bounce on Scale Only, Never Angle:** Scale cube `1.0 → 1.22 → 1.0` along a sine/parabolic arc during the roll, with a soft shadow below that slightly shrinks and fades at the peak of the hop. Any subtle landing settle bounce must apply strictly to `scale`/shadow—never to X/Y/Z rotation angles.

### Exact Final Resting Orientations

| Target Face | `rotateX` (deg) | `rotateY` (deg) | `rotateZ` (deg) |
|---|---|---|---|
| `1` (Front) | `0°` | `0°` | `0°` |
| `6` (Back) | `0°` | `180°` | `0°` |
| `2` (Right) | `0°` | `-90°` | `0°` |
| `5` (Left) | `0°` | `90°` | `0°` |
| `3` (Top) | `-90°` | `0°` | `0°` |
| `4` (Bottom) | `90°` | `0°` | `0°` |

*(No two rolls follow the same spin path, even when rolling the exact same number twice in a row.)*

---

## 6. Reserved Always-On Bottom Banner Ad Slot

Create a reusable `BannerAdSlot` widget pinned at the bottom of every screen (inside `SafeArea(top: false)`):
- Height: fixed `56dp` (matches standard adaptive/320×50 mobile banner height).
- Visual separation: `1dp` top hairline divider (`#DDE1E7`) + `>= 12dp` clear spacing above it before the common dice tray or buttons.
- For this offline build stage, render a clean minimal placeholder (`"Ad Space"` subtle muted label on `#ECEEF2` or invisible reserved height flag controlled by a single `bool showAdPlaceholder = true` constant) so wiring AdMob later takes **one single widget swap** without touching any board or screen layout.

---

## 7. Pause, Back Navigation & Small-Screen Safety

- **System back / top-left back button during active game:** Never discard a match silently. Show a clean minimal confirmation dialog: **`Save & Exit`** (persists state and returns to Home) vs. **`Cancel`** (resume).
- **Compact phone support (`<= 360dp` width or short heights):** Shrink player chip vertical padding slightly and scale the 15×15 board with `min(maxWidth, availableHeight)` so the board, chips, common 3D dice, and bottom banner ad slot **never overflow** on any aspect ratio.
- **No accidental touches:** Ignore taps on the board/dice during animations and bot turns; keep all interactive controls comfortably separated from the bottom banner ad slot.
