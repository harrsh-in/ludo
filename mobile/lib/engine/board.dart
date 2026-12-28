// The numbers of the board (docs/LUDO_RULES.md section 2). A token holds only its steps from its own start square.
const yardSteps = -1;
const lastSharedSteps = 50;
const homeSteps = 56;
const trackLength = 52;
// From the start square of one color to that of the next.
const cellsPerColor = trackLength ~/ 4;
// The highest roll, which brings a token out and rolls again.
const dieSides = 6;

// How far the star of each color is from its start square.
const starSteps = 8;

// The start square of each color, and the star after it.
bool isSafeCell(int cell) =>
    const [0, starSteps].contains(cell % cellsPerColor);
