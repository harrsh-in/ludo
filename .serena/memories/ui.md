# Look rules besides the UI spec

The screens and colors are in `docs/LUDO_UI_SPEC.md`. These habits of the user hold where the spec says nothing.

- Turn words over the board show one at a time, with a gap between turns so they can be read. The gap stays short, as "No move" is very frequent at the start (user choice). Words and times: the two specs.
- The look is a rich game look, for all screens: Baloo 2 font, framed board (user choice). Keep it flat: no edge under buttons, no shading on pins or tokens, no glass-like shine, no heavy shadows. Only the board has a little depth, and the die a soft shadow. Flat stays even for a more game-like look: that comes from big headings, framed panels and seat colored player rows, on every screen (user choice).
- The content of every screen is vertically centered, never stuck under the top bar (user choice).
- A panel has a title only in the online lobby and on Play Online. A title that repeats the obvious is left out (user choice).
- Icons are one big size, 24, the Home size, on every screen (user choice). The marks on the board grow with the board.
- Home has one card for Offline and one for Online. An open game has a play icon and a red cross beside its name, with New game under them. Big Continue buttons were turned down (user choice).
- A cross that quits or removes is a white cross on red, the same in both themes (user choice).
- Pop-ups (dialogs, bottom sheets) have our own design in the same look (user choice).
- App icon: a 3D die showing six on a 3D board with the four seat color yards, on the accent blue, flat. The blue of the Play Store art is the accent too (user choice).
- The web favicon may differ from the app icon, which is too small to read in a tab (user choice). It is the angled die showing six on the four yard colors.
- One bot icon everywhere: the Lucide `bot`, drawn by us with no icon or SVG package (user choice). The icon and the Play Store art have 3D dice, and the board has light and depth. The die on the board mark (Home and Name screen) is seen from an angle like the icon's (user choice), the one 3D die besides the rolling die. An angled die has shaded sides, as all white looked flat.
- Colors stay the light and dark `nudge` palette with the blue accent, not one wine palette for both modes (user choice).
- On the Game screen the die rolls in its corner box, never onto the board, and at rest shows only its top face (user choice).
- Every die, in the app, the icon and the store art, looks like a real ivory one: smooth round edges, sunk near black pips, no thick rim, no cold grey. Its soft shadow falls to the right (user choice).
- A roll tumbles on all 3 axes, shows all 6 faces and never turns back on any axis: always forward, leaning left or right. The whole path is fixed from the number before the roll starts. A roll takes 0.7 to 0.9 s and must not ease to a stop or pause at the end, as both felt slow (user choice).
- The Game screen follows the layout of Ludo King: full width board, small die in the corner of the player to play, pin tokens, names on the yards. Drawn by us, never its artwork (user choice).
- "Turn:" on the Game screen badge and on the saved game card names the player, not the color; the seat color shows in the pin and badge (user choice).
- One UI everywhere: the same kind of thing is the same widget with the same spacing, and the same action has the same word. After a UI change every screen's picture is looked at (`mobile/tool/screens_test.dart`) (user rule).
- Game text uses simple everyday words, for all ages (user choice). Words on screen, the harder word in brackets: game (match), cut (capture), pick (choose a token), Continue (resume), Delete (discard), "No move" (no legal moves), "Roll again!" (bonus roll), "Turn lost" (forfeited). Code names may keep the rule words.
- Contrast: text 4.5:1, outlines and shapes 3:1.
- Every color has a meaning, and nothing is told by color alone.
