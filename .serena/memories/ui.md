# Look rules besides the UI spec

The screens and colors are in `docs/LUDO_UI_SPEC.md`. These habits of the user hold where the spec says nothing.

- The look is a rich game look, for all screens: one deep wine palette in light and dark mode, marigold accent, Baloo 2 font, glossy thick pieces. It replaces the flat minimal look and the `nudge` palette (user choice). Not built yet: the UI spec and the app still show the old look.
- The die rolls in its corner box, never onto the board, and at rest shows only its top face (user choice).
- A roll tumbles on all 3 axes, shows all 6 faces and never turns back on any axis: always forward, leaning left or right. The whole path is fixed from the number before the roll starts. A roll takes 0.7 to 0.9 s and must not ease to a stop or pause at the end, as both felt slow (user choice).
- The Game screen follows the layout of Ludo King: full width board, small die in the corner of the player to play, pin tokens, names on the yards. Drawn by us, never its artwork (user choice).
- Game text uses simple everyday words, for all ages (user choice). Words on screen, the harder word in brackets: game (match), cut (capture), pick (choose a token), Continue (resume), Delete (discard), "No move" (no legal moves), "Roll again!" (bonus roll), "Turn lost" (forfeited). Code names may keep the rule words.
- Contrast: text 4.5:1, outlines and shapes 3:1.
- Every color has a meaning, and nothing is told by color alone.
