# Lacquer toy refresh

The owner found the offline game pale and dull: a flat indigo cloth, muted home colours, small dice that barely move, four different piece shapes and nothing showing which pieces can move. This doc lists every change made for the offline launch. [The design system](system.md) holds the resulting tokens and rules; this page records what changed and why.

## Direction

Channapatna toys from Karnataka: lathe-turned wood, glossy lacquer in saturated red, green, yellow and blue, often with turned bands. The board becomes a lacquered toy set on a deep baingani (aubergine) felt under a lamp. Pieces are turned wooden pawns. Everything a player presses is a lacquered block with a darker lip under it that pushes down when pressed, so the app feels like something you hold rather than a form. Indian families know these toys; no other Ludo app is dressed this way.

The one bold element stays the board with its pawns. Everything around it is deep, quiet felt so the colours glow.

## Tokens

| Role | Value |
|---|---|
| Felt | #2D0F45 baingani, lit to #4A1A6B behind the board and falling to #1F0A31 at the edges, like a lamp over a table |
| Card / ink / thread | #FFFFFF / #1E1030 / #E2D3F2. Thread is secondary text on the felt, 11.7:1. |
| Homes | Red #E0262F, green #0E8C4E, yellow #FFC21F, blue #2463EB. White text on red 4.7:1, green 4.1:1 (18 sp bold and above only), blue 5.2:1; ink on yellow 11.1:1. Each home also has a darker lip shade for its blocks. |
| Type | Anek Latin kept (D30). Title 64 sp, weight 800, width 125. Headings 28 sp, weight 800, width 112. Turn label 20 sp, weight 700. Seat names 18 sp, weight 700. Actions 20 sp, weight 800. |
| Blocks | 16 dp corners, 5 dp lip in a darker shade, 3 dp press travel |
| Board | 12 dp corners, 6 dp white edge, one deep shadow onto the felt |

## Changes

1. Felt background on every screen instead of flat indigo: one radial lamp behind the content, no pattern.
2. Home colours saturated to lacquer red, green, yellow and blue. Yards, home columns, start squares and the centre use them at full strength.
3. One piece shape for every colour: a turned pawn with a round head, a body and a base, glossy highlight top-left, numbered 1–4 on the head. Home shapes (circle, triangle, diamond, square) are gone from pieces, yards, start squares, seat panels, buttons and results. Colour is still never alone: every seat is named in text on its panel, piece buttons and results, and its pieces sit in its own corner.
4. Yards: a white lacquer inset with four coloured nests where the pawns rest. Start squares carry a white ring, star squares a filled star.
5. Movable pieces: each piece the player to move can move is lifted, and a dashed ring in its colour turns around it while a soft halo breathes. The ring stops the moment a piece moves. With reduced motion the ring stays still. This is the one idle motion in the app, and it only runs while the player has to choose.
6. Landing outlines use the pawn shape.
7. Dice: 40 dp white lacquer dice with ink pips and a rim in the seat's colour, so they read on any panel. A roll leaps off the panel, grows to 1.8 times its size while spinning and flicking through faces for 0.8 s, then lands with a bounce and a burst ring in the seat's colour. With reduced motion the number appears at once. The roll never delays the move.
8. Tapping your own die rolls when Roll is offered, as in board-game apps. The Roll button stays the accessible path.
9. Seat panels: the seat to move is a solid block in its colour with its name in white (ink on yellow); the others are dark translucent felt with a colour stripe and pale text. Panels grow from 48 to 56 dp to hold the bigger die.
10. Turn bar: a pawn in the colour of the seat to move leads the label, so whose turn it is shows before you read.
11. Roll button: a lacquered block in the colour of the human seat to roll, with a die glyph, so in pass-and-play each player sees their own colour light up.
12. Piece buttons: white blocks with a lip in the seat's colour, the pawn and the outcome word.
13. Home: a huge wide "Ludo" title over the four pawns standing in a row; play modes as lacquered blocks, Resume yellow, Play against computer red, Play on this phone blue, Play with friends a dim outline with Coming soon.
14. How many players: white blocks showing the pawns that people play, with the number of computers.
15. Results: place 1 is a block in the winner's colour with a larger place number; the others are translucent rows. Play again is a yellow block, Home an outline.

## Kept

Board geometry, turning, tap areas, hop animation, piece button labels, TalkBack summaries, timer cell, screen changes without animation, and every rule. Screens still change without transitions.
