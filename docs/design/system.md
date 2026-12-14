# Familiar board, quiet interface · recommended direction

Keep the traditional Indian cross-shaped track, four coloured homes, safe-star markings and clear centre. Use warm neutral space outside the board, flat tokens, a single type family and restrained elevation. Skip metallic frames, spinning rewards, decorative currencies and flashing turn indicators.

## Proposed tokens

| Role | Starting value |
|---|---|
| Canvas / surface / ink | #F7F5F0 / #FFFFFF / #18232E |
| Primary action | #184B46 with white label |
| Homes | #B42332 red circle, #176747 green triangle, #F2BC37 yellow diamond, #205ABD blue square |
| Type | System sans, 16 sp body, 18 sp actions, 24 sp headings, tabular timer digits |
| Spacing | 4, 8, 12, 16, 24, 32 dp |
| Controls | At least 48 × 48 dp interactive area, 12 dp corner radius |
| Motion | A rolled die tumbles briefly, then shows its number. A moved piece hops square by square, briefly. Reduced motion uses immediate state changes. |

Use dark ink on yellow and light labels on dark homes after contrast checks. Pair every colour with shape, pattern or a text label. Check actual rendered contrast, including focus, disabled and highlight states. Aim for 4.5:1 for body text and 3:1 for meaningful non-text controls.

## Screen anatomy

1. Home shows a clear resume action when appropriate, two play modes and quiet settings. Guest play stays visible during platform sign-in.
2. Lobby shows code, Copy, Share, QR, open seats and named computer seats. Separate Start from the banner. Use the platform share sheet.
3. Match uses a compact turn label, square board, stable timer and a large action area. Use “Your turn • Roll”, “Choose a piece” and “Reconnecting…”. Never show a cached roll as accepted. Announce phase changes with TalkBack without reading every second.
4. Results show the outcome and clear exit or replay options if supported. No rankings service.

A 15-cell-wide board on a 360 dp phone gives at most 24 dp per cell. Do not pretend every cell can be a separate 48 dp target. Highlight legal pieces and provide a second row of large, numbered piece choices with destination previews and accessible labels. Group overlapping pieces. Keep the board visible with large text and test short screens.

## Compact match layout · proposal

Reference screen 360 × 640 dp, portrait. Heights in dp are provisional. The arithmetic is in [investigations](../research/investigations.md#5-tapping-every-legal-choice-on-a-compact-display).

| Region | Height | Content |
|---|---|---|
| Status bar inset | system | None |
| Turn label | 48 | “Your turn • Roll” and a stable timer |
| Board | full width, square | Ringed legal pieces. Tapping one moves it by the die, or out of its yard on a six. |
| Action region | 72 | Roll button, or up to four numbered piece buttons of at least 48 × 48 dp |
| Navigation inset | system | None |

The action region holds either Roll or the piece choices, never both. Each piece button reads like “Red 2, start to square 14”. Places count along the player’s own path: yard, start, square 1–55 (51–55 are the home column), then home. The button shows the piece and its destination; the label gives the full choice. Grouped pieces on one cell appear as separate buttons. Each seat has its own die at its home’s corner of the board, in its colour and shape, showing dots. It never covers track squares, pieces or the action region; on a short screen the board shrinks first. If large text cannot fit, the board shrinks before the action region does.

## Bottom banner

AdMob guidance names banners close to interactive elements as a leading cause of accidental clicks and advises against banners on game screens with continuous interaction. Owner decision: banners appear on lobby and results screens only, never during a live match (D11).

Exclusion zones, where no ad may sit or border without a non-interactive gap:

- Roll, piece choices and board
- Start, Join, Copy, Share and QR controls
- Dialog buttons and back navigation
- System gesture and navigation insets

Reserve the banner region above system insets with a visible separator. The gap size is provisional until ad policy review. Calculate available dimensions before requesting an adaptive banner, which can be 50–150 dp tall. Never overlay or shift a live control when an ad arrives. Suppress the banner when space or policy prevents safe separation. Ad failure, no fill, offline play or missing consent must never block the game. Use test placements only during future development. Do not include an ad SDK in setup.

## Notifications

Ask for Android 13+ notification permission when the player first joins an online room, after a one-line explanation. Never at launch or during offline play. Denial keeps the game fully playable and is not asked again in that room.

## Language

Use message keys such as turn.roll, turn.choosePiece and room.seatsRemaining. Use plural-aware templates with named values. Avoid joining sentence fragments. Keep game-state identifiers separate from English labels. Exercise long strings, larger fonts and bidirectional layouts before adding translations.

| Key | English, ICU message format |
|---|---|
| turn.roll | Your turn • Roll |
| turn.choosePiece | Choose a piece |
| turn.waiting | {name}’s turn |
| turn.missedRoll | {name} missed a turn |
| turn.secondsLeft | {seconds, plural, =1{1 second left} other{{seconds} seconds left}} |
| room.seatsRemaining | {count, plural, =0{Room full} =1{1 seat left} other{{count} seats left}} |
| room.code | Room code {first} {second} |
| piece.choice | {colour} {number}, {from} to {to} |
| seat.computer | Computer |
| seat.disconnected | {name} • Reconnecting… |
| connection.reconnecting | Reconnecting… |
| notify.yourTurn | Your turn • Roll within 20 seconds |
| notify.permissionReason | Get an alert when it is your turn. |
| join.nicknamePrompt | Your name for this game |
| leave.confirm | Leave this game? You can’t come back to it. |
| seat.quit | {name} left the game |
| turn.missedWarning | {count, plural, =1{1 more missed turn and you leave the game} other{{count} more missed turns and you leave the game}} |
| invite.unavailable | This game is not available. Check the code or ask for a new link. |

Read the timer aloud only on phase changes and at a single reminder, not every second. The reminder point is provisional.
