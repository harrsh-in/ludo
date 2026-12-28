// The numbers of the board (docs/LUDO_RULES.md section 2), as in mobile/lib/engine. A token holds only its steps from its own start square.
export const yardSteps = -1;
const lastSharedSteps = 50;
export const homeSteps = 56;
export const trackLength = 52;
// The highest roll, which brings a token out and rolls again.
export const dieSides = 6;

// In turn order, clockwise from the top left corner of the board.
export const seatColors = ['RED', 'GREEN', 'YELLOW', 'BLUE'] as const;
export type SeatColor = (typeof seatColors)[number];

// From the start square of one color to that of the next.
const cellsPerColor = trackLength / seatColors.length;
// How far the star of each color is from its start square.
const starSteps = 8;

// The start square of each color, and the star after it.
export const isSafeCell = (cell: number) =>
  [0, starSteps].includes(cell % cellsPerColor);

// The shared square a token stands on after [steps], or null in the yard, the home column and Home.
export const cellAt = (color: SeatColor, steps: number) =>
  steps < 0 || steps > lastSharedSteps
    ? null
    : (seatColors.indexOf(color) * cellsPerColor + steps) % trackLength;
