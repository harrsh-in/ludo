import 'package:material_ui/material_ui.dart' show BorderRadius, Radius;

// Sizes and timings used in more than one place. Change a value here, not at each use.
const sidePadding = 16.0;
const hairlineWidth = 0.5;
// Thin lines, such as the one above the banner.
const outlineWidth = 1.0;
// The outline of boxes, rows and rings.
const boldOutlineWidth = 2.0;
// The flat frame around a panel, like the edge around the board.
const panelFrameWidth = space4;
// Touch targets are at least this big.
const tapTargetSize = 48.0;

// Spacing scale for gaps and padding.
const space2 = 2.0;
const space4 = 4.0;
const space6 = 6.0;
const space8 = 8.0;
const space12 = 12.0;
const space14 = 14.0;
const space16 = 16.0;
const space20 = 20.0;
const space24 = 24.0;

const mediumIconSize = 20.0;
const largeIconSize = 24.0;

// The smallest and the biggest board mark. In between it grows with the height of the phone.
const boardMarkSizes = (96.0, 176.0);
// The raised edge around a board.
const boardFrameWidth = space8;
const seatTokenSize = 32.0;
const appBarHeight = 52.0;
// The box behind an icon button. Its tap area is still [tapTargetSize].
const iconTileSize = 40.0;
const buttonHeight = 56.0;
// A button inside a card, as seen. Its tap area is still [tapTargetSize].
const smallButtonHeight = 40.0;
// How far the solid side of a board shows below its face.
const lipHeight = 2.0;
// A standard banner ad with its margin (docs/LUDO_UI_SPEC.md section 6).
const bannerHeight = 56.0;

// The die and its box in a corner of the Game screen (docs/LUDO_UI_SPEC.md, screen 3). Small, so the board stays big (user choice). The compact sizes are for short phones.
const dieBoxSize = 60.0;
const compactDieBoxSize = 48.0;
const dieSize = 40.0;
const compactDieSize = 32.0;
// A phone this narrow, or narrower, gets the compact die boxes (docs/LUDO_UI_SPEC.md section 7).
const compactScreenWidth = 360.0;
// How high a tapped die is held, in die edges, until the server tells its number.
const heldDieLift = 0.6;

// The only corner of the app (user choice). Flutter makes it smaller on a shape that is too small for it.
const _corner = Radius.circular(16);
const corners = BorderRadius.all(_corner);
// For what stands on an edge, such as bottom sheets.
const topCorners = BorderRadius.vertical(top: _corner);

// Motion: [fadeDuration] for a color or icon that changes in place, [slideDuration] for anything that moves, grows or is replaced.
const fadeDuration = Duration(milliseconds: 150);
const slideDuration = Duration(milliseconds: 250);
// The music fades out and back in, so it never cuts.
const musicFade = Duration(milliseconds: 300);

// The steps of a turn (docs/LUDO_RULES.md sections 5 and 8). A range is in milliseconds, and each time is drawn from it anew.
// Long enough to read whose turn it is (user choice).
const botRollWait = (800, 1200);
const botMoveWait = (350, 900);
// A person's die opens this long after the turn starts, so the word on screen can be read (user choice).
const personRollWait = Duration(milliseconds: 500);
const rollTime = (700, 900);
const noMovesPause = Duration(milliseconds: 1200);
const threeSixesPause = Duration(milliseconds: 1500);
const autoMovePause = Duration(milliseconds: 350);
// For each square a token moves.
const stepDuration = Duration(milliseconds: 150);
// Online, a phone this far behind the server jumps to the newest step (docs/ONLINE.md).
const maxStepLag = Duration(seconds: 3);
// Online, what a person has for each tap (docs/ONLINE.md). The server counts it, and the app only draws it.
const tapTime = Duration(seconds: 20);

// What the Game screen only shows. It holds no step up.
const captureDuration = Duration(milliseconds: 450);
const swingDuration = Duration(milliseconds: 600);
// A message lasts through the longest pause.
const pillDuration = threeSixesPause;
