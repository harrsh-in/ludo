# Ludo — Minimal Classic Indian UI & UX Specification

This document defines the complete visual design, screen flow, responsive layout, 3D tumbling dice animation, and reserved banner ad slot for the Flutter Ludo app. It pairs directly with **`LUDO_RULES.md`**.

---

## 1. Design Principles

1. **Classic Indian Cardboard Board First:** The 15×15 board looks like the nostalgic white Ludo board every Indian grew up with—crisp white track squares, bold primary Red/Green/Yellow/Blue yards, thin dark borders, and classic star icons on safe cells. No neon, no clutter, no heavy gradients.
2. **Flat and calm:** Buttons, cards and pins are flat. Only the board has a little depth: a thin solid lip below its frame and light shading on it. No glass shine, no blurred grey shadows except the die's, no confetti, no moving background.
   - **One game look on every screen:** a big bold heading in the top bar, icon buttons as flat tiles, and switches with a check or a cross.
   - **Panel:** a part of a screen is a surface in a flat frame, like the board. It has a big heading only where that says more than the heading of the screen (Play Online and Lobby). Pop-ups and the cards of Home use the same frame.
   - **Centered:** what is under the top bar stands in the middle of the screen, on every screen. A sticky button stays at the bottom.
   - **Seat row:** a player is one row, tinted and framed in the seat color once a color is picked, like the turn badge.
3. **The layout of the popular Ludo games:** The board, in its raised frame, is as wide as the phone. A small **3D die** sits in the corner box of the player to play. Our own drawing only, no artwork of another game.
4. **Always-On Bottom Banner Ad Safety:** Reserve a dedicated, isolated banner slot pinned to the very bottom edge of the screen with clean spacing (`>= 12dp`) separating it from the dice tap zone to prevent accidental taps.
5. **Simple words:** people of all ages play. Use short, everyday words.

---

## 2. Visual System & Color Tokens

The screens around the board (backgrounds, cards, text, outlines, accent) use the light and dark palette of `mobile/lib/core/app_colors.dart`, the same as the user's app `nudge`. It replaces `appBackground`, `textPrimary` and `textSecondary` below, and the banner colors of section 6. The board, the tokens and the seat colors look the same in both themes.

All text is in **Baloo 2** (OFL), bundled in the app: bold (700) for titles, names and buttons, medium (500) for the rest.

| Token | Value | Usage |
|---|---|---|
| `boardSurface` | `#FFFFFF` | Main track cells and outer board frame |
| `boardBorder` | `#2B2B2B` | Crisp thin grid lines (`1.0–1.5dp`) and yard frames |
| `appBackground` | `#F6F7F9` | Clean neutral off-white screen backdrop behind the board |
| `textPrimary` | `#1A1D21` | Player names, headings, primary labels |
| `textSecondary` | `#5F6672` | Bot tags, subtle subtitles, inactive player names |
| `seatRed` | `#E93323` | Red yard, start tile, home column, tokens, active border |
| `seatGreen` | `#428A24` | Green yard, start tile, home column, tokens, active border |
| `seatYellow` | `#F8DF4B` | Yellow yard, start tile, home column, tokens, active border |
| `seatBlue` | `#4A97E8` | Blue yard, start tile, home column, tokens, active border |
| `dieFace` | `#F8F3EA` | Ivory 3D die with very round, smooth edges, no hard line between two faces |
| `dieShade` | `#8C7B68` | Warm shade on the sides away from the light, and a thin edge around the die |
| `dicePip` | `#1E1A1B` | Near black, sunk pips on every face, lighter on the side away from the light, one bigger pip for face `1` |
| `adSlotBg` | `#ECEEF2` | Neutral placeholder strip for future always-on banner ad |

*Note on Yellow readability:* When rendering text on Yellow surfaces (or highlighting Yellow's active chip), use dark text (`#1A1D21`) rather than white text so contrast stays crisp.

---

## 3. Navigation & Screen Flow

Online play adds its own screens (section 8).

```
First start: Name Screen ──[Save name]──→ Home Screen (later starts open Home directly)

Home Screen
  ├── [Settings icon] ────────────────────────────────────→ Settings Screen
  ├── [▶ continue] (only with a saved game) ───────────────→ Game Board Screen
  └── [Play Now] or [New game] ───────────────────────────→ New Game Screen
                                                                  ↓ [Start Game]
                                                            Game Board Screen
                                                                  ↓ [All ranked]
                                                            Game Over Screen
                                                              ├── [Play Again] ──→ Game Board Screen (same names, colors & bots)
                                                              └── [Home] ────────→ Home Screen
```

---

## 4. Screen-by-Screen Specification

### Pop-ups
Dialogs and bottom sheets are our own cards, in the frame of a panel. A sheet has a grip and a centered big title. A dialog has a centered title and message over two full width buttons, the action on top and **Cancel** below.

The questions about a game have these words, the same everywhere:

| When | Title | Message | Button |
|---|---|---|---|
| Back in a game, offline | Leave the game? | You can continue it from Home. | Leave |
| Back in a game, online | Leave the game? | A bot plays for you till you return. | Leave |
| Back in the lobby, host | Quit this game? | It ends for everyone. | Quit |
| Back in the lobby, others | Quit this game? | You can join again with the code. | Quit |
| `×` on Home, offline | Quit this game? | It will be deleted. | Quit |
| `×` on Home, online game under way | Quit this game? | A bot will play for you. You cannot come back. | Quit |
| `×` on Home, online lobby | The same as Back in the lobby | | |
| A new game while one is open | Start a new game? | Your open game will be quit. (Online, the words of its `×` follow.) | Start new |

### Buttons
The main button of a screen is filled in the accent. A quieter button is outlined. A grey fill always means it is off.

### The board mark
The board lying back in its frame, with the die standing on it. The die is seen from an angle, corner first, as on the app icon: three faces in sight. Its shadow is the one of section 5. It grows with the height of the phone.

### Screen 0: Name Screen (first start only)
The player's name is the profile on this phone. It is saved on the phone and used in every later session.
- The board mark, the question `"What is your name?"`, one name field (max `14` characters, blank cannot be saved) and a **Save name** button.
- Google's Play Games screen asks a player who has not linked it (section 8). With Play Games linked, then or before, the field is filled with its name, unless something was typed.
- **Bottom Banner Ad Slot**.

### Screen 1: Home Screen
Minimal, centered, fast launch (fits comfortably on a single phone screen with zero scrolling):
- **Top bar:** Clean row with small icon buttons on the right:
  - Settings
  - How to Play (opens a short bottom sheet summarizing core rules)
- **The board mark over the app title** in the upper-middle area. Its die is thrown once in place as the screen opens.
- **Player name** under the title. It is changed only in Settings.
- **Two cards**, one for each way to play, always there and looking the same: icon, name and note.
  - `"Offline"`, with `"On this phone"` or, with a saved game, `"Turn: Rohan"`.
  - `"Online"`, with `"With friends"` or, for a lobby, `"Not started yet"`.
- **With no open game** a card has one small filled button: **Play Now** or **Play Online**.
- **With an open game** it has a filled play icon (continue) and a `×` (quit) filled in red beside the name, and a small outlined **New game** button under them. **New game** asks `"Start a new game?"` at once. With a yes the open game is quit, and New Game or Play Online opens.
- No mode cards on Home: the New Game screen decides who plays.
- **Bottom Banner Ad Slot** (`50–60dp` reserved height inside bottom `SafeArea`).

### Screen 2: New Game Screen
- **Top bar:** Back button + screen title (`"New Game"`).
- **A panel with 4 seat rows.** The first is the profile player: always human, no switch. The other three start as bots and have a **Bot** switch, so any of the 4 modes can be set.
  - Left: token dot. No color is chosen in advance. A human taps the dot and picks a color in a bottom sheet. A color of another player is dimmed and shows that player's name. A tap on their own color clears it. The color name is written under the player's name.
  - Human: name field. The first is filled with the profile name (a change here is for this game only), the others with `"Player 2"`, `"Player 3"`, `"Player 4"`. Max length `14`, blank falls back to the default. A tap selects the whole name.
  - Bot: disabled row with a random name out of Kabir, Rohan, Kiara and Navya, and a robot icon. A bot whose name a person has takes the unused one. Bots take the leftover colors once every human has picked.
- **Sticky Start Game button** above the reserved bottom banner ad slot, disabled until every human has a color. A thin line stands over every sticky button, so content that scrolls goes under it cleanly.
- **Bottom Banner Ad Slot** (`50–60dp` reserved height).

### Screen 3: Game Board Screen (Vertical Layout Budget)
Designed strictly for portrait phones so **every element is visible at once with zero scrolling**:

```
┌──────────────────────────────────────┐
│  ←   [Turn Badge]             ⓘ      │  Compact Top Bar
├──────────────────────────────────────┤
│ [Red pin][die box]  [box][Green pin] │  Upper 2 corners (~60dp)
│┌────────────────────────────────────┐│
││         Classic 15 × 15            ││  Square Ludo Board in an 8dp frame (frame = screenW)
││           Ludo Board               ││  4 yards + 52 white cells + 4 home cols + center
│└────────────────────────────────────┘│
│ [Blue pin][die box] [box][Yellow pin]│  Lower 2 corners (~60dp)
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
  - Inside each yard: a white rounded square, slightly raised, with 4 circular token wells in that seat's color.
  - On each yard: the player's name in white with a dark edge (top for the upper yards, bottom for the lower ones), with a robot icon for a bot. A finished player's place (`1st`, `2nd`, `3rd`) shows in the middle.
  - The yard of the player to play blinks darker.
- **Cross arms (`3` cells wide):** Crisp **white** cells (`#FFFFFF`) with thin dark borders (`#2B2B2B`).
- **Colored start cells:** First cell exiting each yard filled in that seat's color.
- **Safe star cells (`8, 21, 34, 47`):** White cell with an outlined light grey star.
- **Frame:** a pale, flat edge of `8dp` around the board, the same in both themes.
- **Private home columns:** 5 solid-colored cells leading toward the center triangle for each seat.
- **Center Home (`3×3`):** Split cleanly into 4 diagonal colored triangles pointing inward, lightly shaded as if lit from above. A thin arrow in the seat color at the entry to each home column.

#### Turn Badge
- A pin in the seat color and `"Turn: <player name>"`, tinted and framed in that color. A name too long for the bar ends in `…`.

#### Player Corners (Above & Below Board)
- Right outside their yard (Red top-left, Green top-right, Blue bottom-left, Yellow bottom-right): a pin in the seat color and a die box. The right corners mirror the left ones.

#### Tokens & Interaction Feedback
- Map-pin tokens: a white drop with a head in the seat color, standing on a ring. The pin rises above its square.
- **Legal-to-move highlight:** Animated pulsing outer ring (and slight scale bump) on every legal token while in `WAITING_FOR_TOKEN_SELECTION`. A tap on or near the pin picks it.
- **Overlapping tokens:** When 2+ tokens occupy the same square, automatically scale them down and arrange them in a tight non-overlapping offset grid inside the cell so every color remains visible and tappable: 2 tokens at about `60%`, 3 or 4 at `50%`, 5 to 9 at `33%`, 10 or more at `25%`.
- **Floating Status Pill:** Small non-blocking pill centered lightly over the middle of the board for key events. One message at a time, for up to ~1.5 seconds or until the next one:
  - `"No move"`
  - `"Roll again!"`
  - `"Cut!"`
  - `"Three 6s! Turn lost"`
  - `"<player name>'s turn"`, for a person or a bot, when the turn passes and for the first turn on screen, for example `"Kabir's turn"`, in the same look as the others

#### 3D Die Box
- Only the box of the player to play holds the **3D cube** (`~40dp`), tinted and framed in that color, like the turn badge. The other boxes are empty and quiet. A roll throws the die inside that box (section 5).
- When a person has to roll, an arrow bounces beside the box, from ~0.5 s after the turn starts. A tap on the corner then rolls. Bot turns take no tap.
- No prompt text on screen. A screen reader hears it, for example `"Player 1 • Tap to roll"`.

### Screen 4: Game Over / Podium Screen
Minimal celebratory summary card:
- **Title:** `"Game Over"` with a clean trophy icon for 1st place.
- **Ranked list (1st → 4th)** in a panel, one seat row each: seat color dot, player/bot name, rank badge (`1st`, `2nd`, `3rd`, `4th`), and optional lightweight stat chip (cuts, sixes rolled). The winner has the trophy and a badge in the accent.
- **Actions:**
  - Primary button: **`Play Again`** (restarts immediately with the same mode and names)
  - Secondary button: **`Home`** (returns to Home screen and clears saved match)
- **Bottom Banner Ad Slot** (`50–60dp` reserved height).

### Screen 5: Settings Screen
- **Top bar:** Back button + screen title (`"Settings"`).
- Three panels, in this order. Every row has the same height, and a tap anywhere on a switch row changes it:
  - The player:
    - **Your name**, with a pencil. A tap opens a bottom sheet to change it.
    - **Sign in with Play Games**, with the game controller of Google Play in the text color, only while Play Games is signed out. A tap opens Google's screen, and a message says how it went.
  - The game:
    - **Sound** switch.
    - **Vibration** switch.
    - **Theme:** `Phone`, `Light`, `Dark`. `Phone` follows the phone and is chosen at first.
  - Privacy:
    - **Privacy policy**, which opens `https://ludo.harrsh.com/privacy` in the browser.
    - **Delete online profile**, with a red bin, only when there is one (section 8). A tap asks first.
- **Bottom Banner Ad Slot**.

### Sounds
Short sounds: the die when it is thrown (a recording of a real die, played a little faster or slower so it ends with the throw), and our own tick for each square a token hops, falling tone for a cut and three rising notes when a token gets home.

A gentle tune loops before a game: on the name screen, Home, New Game and the Game screen until the die is rolled. After a game is continued it plays until the next roll, and after **Play Again** until the first roll. It is silent in Settings, from that roll to the end of the game, and while the app is out of sight. It fades out, and goes on later from where it was.

The sounds and the tune are off with the Sound switch.

---

## 5. 3D Dice Throw Specification

A **real 6-sided 3D cube** with round edges, drawn in pure Flutter with perspective (`setEntry(3, 2, 0.001)`), lit from the top left. **No animation package.** The rules below are for the die of the Game screen, seen straight from above. The die of the board mark differs (section 4).

### Animation Behavior
1. **Truth first:** Before the throw starts, `SecureGameRng.rollDice()` gives the exact `targetValue` (`1..6`).
2. **Stays in its corner:** The die is thrown inside its box and never goes onto the board. At rest it shows only its top face.
3. **Path fixed before the roll:** The whole throw is worked out from the face shown and `targetValue` before it starts, and always stops flat on `targetValue`.
4. **All 3 axes, never back:** A spin of `2` turns about one tilted axis, with the way to the new face blended in. It always rolls **forward** (up the screen) with the same twist, and leans left or right. No axis ever turns back during the roll.
5. **All 6 faces** are seen during the throw, and `targetValue` never comes on top just before the end, leaves and comes back.
6. **Motion:** A toss and a small bounce. It slows only a little and lands flat still moving, with no slow crawl and no pause at the end. `0.7` to `0.9` seconds, random (`SecureGameRng`).
7. **Shadow and height:** A soft shadow, dark close to the die and faint further out, falls to the right. A higher die looks bigger, with a softer and fainter shadow further away. No corner ever goes into the floor of its box.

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
- Until an ad SDK is added, render a clean minimal placeholder (`"Ad Space"` subtle muted label on `#ECEEF2` or invisible reserved height flag controlled by a single `bool showAdPlaceholder = true` constant) so wiring AdMob later takes **one single widget swap** without touching any board or screen layout.

---

## 7. Pause, Back Navigation & Small-Screen Safety

- **System back / top-left back button during active game:** Never discard a match silently. Once a die has been rolled, ask `"Leave the game?"`: **Leave** (the match is saved, back to Home) vs. **Cancel** (resume). Before the first roll there is nothing to keep, so Back goes Home with no question.
- **Compact phone support (`<= 360dp` width or short heights):** Shrink the die boxes slightly and scale the 15×15 board with `min(maxWidth, availableHeight)` so the board, corners, die and bottom banner ad slot **never overflow** on any aspect ratio.
- **No accidental touches:** Ignore taps on the board/dice during animations and bot turns; keep all interactive controls comfortably separated from the bottom banner ad slot.

---

## 8. Online Play

Same look, pop-ups and banner slot as the other screens. How online games work: **`ONLINE.md`**.

### Home
- The `"Online"` card of screen 1. Its play icon opens the open game. Its `×` quits it for good, after a question: a bot takes the seat, or in the lobby the seat is free again, and a host ends the lobby for everyone.

### Play Online Screen
- **Top bar:** Back button + `"Play Online"`.
- Two separate panels, `24dp` apart:
  - `"Create a new game"` with the **Create Game** button.
  - `"Join with a code"` with a field for the 6 digit game code (digits only) and a **Join** button, off until 6 digits are typed.
- While the server is asked, a spinner with a message takes the place of both panels: `"Signing in..."`, `"Making your game..."` or `"Joining the game..."`. If it fails, the panels come back with the typed code.
- With Play Games signed in, opening the screen signs in online first, and a running game of that profile opens.
- A link to a game opens this screen with the code filled in, and Back goes Home. Nothing is joined until **Join** is tapped.
- A link to a game, or a Home that could not reach the server, can lead here with another game open. Then **Create Game** and **Join** ask `"Start a new game?"` first. A wrong code asks nothing and keeps the open game.

### Waiting for the Server
- A spinner in the accent with a short message. It stands still when the phone asks for no animations.
- Before a game is on screen: `"Connecting..."`, or `"Reconnecting..."` after the line was lost.
- In the lobby and the game, a small spinner beside `"Reconnecting..."`. Until the line is back, nothing that needs the server takes a tap, and no arrow or ring asks for one.

### Lobby Screen
- **Top bar:** Back button + `"Online Game"`.
- A `"Game code"` panel:
  - **The game code in six flat ivory tiles**, one digit each, in the die colors (`dieFace`, `dieShade`, `dicePip`). The one thing that stands out on this screen.
- A `"Players"` panel, with how many have joined (`"1 of 4"`) beside the heading.
- One seat row for each person: seat token, name, and `"Host"`, `"You"` or `"Away"`. A tap on the own row opens the color sheet of screen 2. The host can remove another person, after a question.
- The empty seats are one quiet row: `"Bots take the empty seats"`.
- Sticky at the bottom: **Share** (secondary), which opens the share sheet of the phone with the link and the code, and for the host **Start Game** beside it, with the reason over them while it is off (`"Wait for a friend to join."` or `"Every player needs a color to start."`). The others read `"Waiting for <host> to start"`.

### Online Game Screen
The Game Board Screen (screen 3), with:
- A line of one fixed height under the top bar: what is left of the 20 seconds as an accent bar with the seconds, or `"A bot is playing this turn"`, or `"Reconnecting..."`. The bar stands still when the phone asks for no animations.
- A wifi-off mark beside the name of a person who is away, on their yard.
- For the host, a **Remove a player** button in the top bar: pick the player, then a question.
- Only the own die takes taps.
- Every roll and move is shown in full and in order, also when the network is slow. A phone more than 3 seconds behind jumps to the newest step.
- A tap shows at once: the own die lifts until the server tells the number, and the own token starts to move.

### Back in an Online Game
In a game under way, **Leave** keeps the seat. In the lobby nothing has started, so **Quit** gives the seat up, and a host who quits ends the game for everyone. Words: the table of pop-ups (section 4).

### Game Over, Online
**Play Again** for the host. The others read `"The host can start again."`

### Words
Where Google can fix a refused proof, its own screen opens first.

| When | Words |
|---|---|
| No network | `"No internet. Try again."` |
| Wrong code | `"No game has this code."` |
| Full game | `"This game is full."` |
| Removed by the host | `"The host removed you from this game."` |
| Opened on another phone | `"This game is open on another phone."` |
| App too old | `"Please update the app."` |
| Game gone | `"This game has ended."` |
| Over a limit | `"Too many tries. Wait a minute."` |
| Another game still open | `"You are in another game. Find it on Home."` |
| App not from Google Play | `"Install Ludo from Google Play."` |
| The app cannot be checked | `"Cannot check the app now. Try again later."` |
| Played in an emulator of a PC | `"Online play needs a phone or tablet."` |
| An app can see or control the screen | `"Close apps that can see your screen, then try again."` |
| An app can draw over the screen | `"Stop apps that draw over the screen, then try again."` |
| Play Protect off, not scanned yet, or harmful apps found | `"Turn on Play Protect, scan, and remove harmful apps."` |
| Phone fails the strong security check | `"Update the security of your phone first."` |
| Too many checks of the app | `"Too many tries. Try again later."` |
| Anything else | `"Something went wrong. Try again."` |
