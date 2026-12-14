# Card board on indigo cloth

Keep the traditional Indian cross-shaped track, four coloured homes, safe-star markings and clear centre. The board is a white printed card lying on indigo-dyed cotton, like a dhurrie or block-printed cloth. The board is the one bold element; everything around it stays flat and quiet. Everything a player touches (board, dice, Roll and piece buttons) is white card; text off the card sits on the cloth. Flat tokens, one type family, one shadow, under the board. Skip metallic frames, spinning rewards, decorative currencies and flashing turn indicators.

## Proposed tokens

| Role | Starting value |
|---|---|
| Cloth / card / ink / thread | #253461 / #FFFFFF / #18232E / #C9D0E6. Thread is secondary text on the cloth. |
| Board card | 6 dp white edge and the screen’s only shadow, so the dark yards never meet the cloth |
| Primary action | White card with ink label, like the board and dice |
| Homes | #B42332 red circle, #176747 green triangle, #F2BC37 yellow diamond, #205ABD blue square |
| Type | Anek Latin, bundled with the app (SIL Open Font License), one variable file with weight and width axes. 16 sp body, 18 sp actions, 20 sp turn label, 24 sp headings, 32 sp result places, tabular timer digits. Under large text the turn label narrows to width 75 before it wraps. Anek’s Devanagari, Bengali, Tamil and other Indian scripts join with translations. |
| Spacing | 4, 8, 12, 16, 24, 32 dp |
| Controls | At least 48 × 48 dp interactive area, 12 dp corner radius |
| Motion | A rolled die tumbles for half a second, then shows its number. A moved piece hops square by square, 100 ms a square, while the other pieces stay put until it lands; the game itself has already moved on, so the hop never delays a window or the next action. Nothing else moves: screens change without transitions, no idle motion. Reduced motion uses immediate state changes and no button ripples. |

Use dark ink on yellow and light labels on dark homes after contrast checks. White on the cloth is about 12:1 and thread about 7.7:1. Red and blue yards against the cloth are under 3:1, which is why the board keeps its white edge. Pair every colour with shape, pattern or a text label. Check actual rendered contrast, including focus, disabled and highlight states. Aim for 4.5:1 for body text and 3:1 for meaningful non-text controls.

## Screen anatomy

1. Home shows a clear resume action when appropriate, three play modes as large card buttons on the cloth (Play against computer, Play on this phone, Play with friends) and quiet settings. Play on this phone asks “How many players?” with one large card each for 2, 3 and 4 players, showing the homes they play and how many computers take the empty seats; choosing starts the game, and Back from the game returns home. Two players sit opposite as red and yellow; three are red, green and yellow. Guest play stays visible during platform sign-in. Play with friends shows “Coming soon” and cannot be used until online rooms exist. Back from an offline game keeps it: Resume game returns to it until its results show, and the game carries on meanwhile.
2. Lobby shows code, Copy, Share, QR, open seats and named computer seats. Separate Start from the banner. Use the platform share sheet.
3. Match uses a turn bar with a stable timer, seat panels above and below a square board, and a large action area. Use “Your turn to roll”, “You rolled 4. Choose a piece” and “Reconnecting…”. Never show a cached roll as accepted. Announce phase changes with TalkBack without reading every second.
4. Results list places 1–4 with each seat’s shape, colour name and player name, place numbers at 32 sp, then clear exit or replay options if supported. No rankings service. A finished game keeps its last board for 1.5 s, so the last piece is seen landing, then the results take its place. Offline the player is “You” and bots “Computer”; in pass-and-play no seat is “You”: each human row reads like “Red, Player” and each bot “Green, Computer”; the options are Play again and Home. TalkBack reads each row as one line.

A 15-cell-wide board on a 360 dp phone gives at most 24 dp per cell. Do not pretend every cell can be a separate 48 dp target. Highlight legal pieces and provide a second row of large, numbered piece choices with destination previews and accessible labels. Group overlapping pieces. Keep the board visible with large text and test short screens.

## Compact match layout · proposal

Reference screen 360 × 640 dp, portrait. Heights in dp are provisional. The arithmetic is in [investigations](../research/investigations.md#5-tapping-every-legal-choice-on-a-compact-display).

| Region | Height | Content |
|---|---|---|
| Status bar inset | system | None |
| Turn bar | 40 | “Your turn to roll” on the left; the timer on the right in a fixed two-digit cell, so nothing shifts as it ticks |
| Seat panels | 48 | The two seats drawn at the top: home shape, name and die |
| Board | full width less the 6 dp card edge, square | Ringed legal pieces. Tapping one moves it by the die, or out of its yard on a six. A tap counts within one cell of a ringed piece’s centre, about 48 dp across on a 360 dp phone, and picks the nearest. A tap that could mean two ringed pieces, because they share a square or the nearer is not clearly nearer by half a cell, moves neither; the piece buttons still offer both. |
| Seat panels | 48 | The two seats drawn at the bottom, the player’s own on the left |
| Action region | 72 | Roll button, or up to four numbered piece buttons of at least 48 × 48 dp |
| Navigation inset | system | None |

The regions add up to 568 dp: the reference screen less a 24 dp status bar and a 48 dp navigation bar.

Each phone turns the board so its own home is drawn bottom-left, nearest the thumb and the action region. Seats keep their clockwise order: seen from red, green is top-left, yellow top-right and blue bottom-right. Only the drawing turns; positions, rules and messages are unchanged. A pass-and-play match draws its first player's home bottom-left and never turns; the turn bar names the colour to move, like “Yellow’s turn to roll” and “Yellow rolled 4. Choose a piece”, and calls a bot by colour, like “Green computer’s turn”. Its seat panels show each human’s colour and each bot as Computer; TalkBack reads a bot’s panel and board line as “Green computer”. The 5-second timer reminder comes in every human’s window.

The action region holds either Roll or the piece choices, never both. Each piece button’s label reads like “Red 2, start to square 14”. Places count along the player’s own path: yard, start, square 1–55 (51–55 are the home column), then home. The button shows the piece and one word for what the move does: Out, Capture, Sent back (onto an opponent block), Home, Safe (start, star or home column) or Move. The label gives the full choice and adds the outcome when the places alone do not say it, like “Red 2, square 5 to square 8, safe square”. Grouped pieces on one cell appear as separate buttons. When it is the player’s move, each ringed piece also shows a faint outline of its shape, with its number, on the square it would land on. Outlines that land on one square share it like grouped pieces. They sit above other pieces, so a capture still shows, and under every ringed piece.

TalkBack reads the board as one summary, the player’s seat first and then clockwise, each piece by number and place along its own colour’s path, like “Red, you: 1 yard, 2 square 14, 3 start, 4 home”. Board taps add no TalkBack nodes; the piece buttons are the accessible path.

Each seat has a panel beside its home’s corner of the board, holding its home shape, its name and its own die in its colour, showing dots. The seat to move has a white card panel; the others are outlines on the cloth with thread text. The change is instant, never animated. Each die keeps showing its seat’s last accepted number until that seat rolls again, and is blank before its first roll. Every accepted roll tumbles, the same number twice included; the move is offered at once, never after the tumble. TalkBack reads a panel as “Green, last roll 5”. A panel never covers track squares, pieces or the action region; on a short screen the board shrinks first. If large text cannot fit, the board shrinks before the action region does.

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

The app's string table is apps/mobile/lib/l10n/app_en.arb, generated into `AppLocalizations` by Flutter's gen-l10n. Each key below becomes its ARB name without the dot, in camel case: turn.roll is `turnRoll`. A new language is one more ARB file. Tests check every match screen state on 320 dp at text scale 2.0 with a long pseudo-translation.

| Key | English, ICU message format |
|---|---|
| action.roll | Roll |
| turn.roll | Your turn to roll |
| turn.choosePiece | You rolled {die}. Choose a piece |
| turn.rollNamed | {name}’s turn to roll |
| turn.choosePieceNamed | {name} rolled {die}. Choose a piece |
| turn.waiting | {name}’s turn |
| turn.otherRolled | {name} rolled {die} |
| turn.gameOver | Game over |
| turn.missedRoll | {name} missed a turn |
| turn.secondsLeft | {seconds, plural, =1{1 second left} other{{seconds} seconds left}} |
| room.seatsRemaining | {count, plural, =0{Room full} =1{1 seat left} other{{count} seats left}} |
| room.code | Room code {first} {second} |
| board.label | Board. Squares count along each colour’s own path. |
| board.seat | {colour}: {pieces} |
| board.seatYou | {colour}, you: {pieces} |
| board.piece | {number} {place} |
| piece.choice | {colour} {number}, {from} to {to} |
| piece.choiceOutcome | {colour} {number}, {from} to {to}, {outcome, select, capture{captures a piece} sentBack{sent back to its yard} other{safe square}} |
| outcome.out / .capture / .sentBack / .home / .safe / .move | Out / Capture / Sent back / Home / Safe / Move |
| colour.red / .green / .yellow / .blue | Red / Green / Yellow / Blue |
| place.yard / .start / .home | yard / start / home |
| place.square | square {number} |
| seat.lastRoll | {name}, last roll {die} |
| seat.computer | Computer |
| seat.player | Player |
| seat.colourComputer | {colour} computer |
| seat.disconnected | {name} is reconnecting |
| connection.reconnecting | Reconnecting… |
| notify.yourTurn | Your turn to roll. You have 20 seconds. |
| notify.permissionReason | Get an alert when it is your turn. |
| join.nicknamePrompt | Your name for this game |
| leave.confirm | Leave this game? You can’t come back to it. |
| seat.quit | {name} left the game |
| turn.missedWarning | {count, plural, =1{1 more missed turn and you leave the game} other{{count} more missed turns and you leave the game}} |
| invite.unavailable | This game is not available. Check the code or ask for a new link. |
| results.playAgain | Play again |
| results.title | Results |
| results.place | Place {place}: {colour}, {name} |
| results.home | Home |
| home.playComputer / .playPhone / .playFriends | Play against computer / Play on this phone / Play with friends |
| home.comingSoon | Coming soon |
| home.resume | Resume game |
| players.title | How many players? |
| players.count | {count, plural, other{{count} players}} |
| players.computers | {count, plural, =0{No computers} =1{1 computer} other{{count} computers}} |
| seat.you | You |

Read the timer aloud only on phase changes and at a single reminder, not every second. The reminder comes at 5 seconds left in the player's own window; the point is provisional.
