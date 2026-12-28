// The rules of a match (docs/LUDO_RULES.md), as in mobile/lib/engine. No function changes a match: each gives a new one.
import type { SeatColor } from './board';

import {
  cellAt,
  dieSides,
  homeSteps,
  isSafeCell,
  seatColors,
  yardSteps,
} from './board';
import { pickOne } from './secure-random';

// A seat and a match in the saved form of docs/LUDO_RULES.md section 9, the same one the app writes.
export interface Seat {
  captures: number;
  color: SeatColor;
  displayName: string;
  // The place taken, or null while still playing.
  rank: number | null;
  sixes: number;
  tokens: readonly number[];
  type: 'BOT' | 'HUMAN';
}

export interface Match {
  activeSeatIndex: number;
  consecutiveSixes: number;
  // The roll that waits to be moved, or to pass the turn.
  lastDieValue: number | null;
  schemaVersion: 1;
  // One per color, in turn order.
  seats: readonly Seat[];
}

export type RollOutcome = 'canMove' | 'noMoves' | 'threeSixes';

export const inYard: readonly number[] = [
  yardSteps,
  yardSteps,
  yardSteps,
  yardSteps,
];

// This many 6s in a row lose the turn.
const sixesToForfeit = 3;

// Anyone may be first (user choice).
export function startMatch(
  players: readonly Pick<Seat, 'color' | 'displayName' | 'type'>[],
): Match {
  const seats = players
    .toSorted(
      (first, second) =>
        seatColors.indexOf(first.color) - seatColors.indexOf(second.color),
    )
    .map((player) => ({
      ...player,
      captures: 0,
      rank: null,
      sixes: 0,
      tokens: inYard,
    }));
  return {
    activeSeatIndex: pickOne(seats.keys()),
    consecutiveSixes: 0,
    lastDieValue: null,
    schemaVersion: 1,
    seats,
  };
}

export function activeSeat({ activeSeatIndex, seats }: Match): Seat {
  const seat = seats[activeSeatIndex];
  if (seat === undefined) {
    throw new Error('no seat to play');
  }
  return seat;
}

export const isOver = ({ seats }: Match) =>
  seats.every((seat) => seat.rank !== null);

const finishedIn = (seats: readonly Seat[]) =>
  seats.filter((seat) => seat.rank !== null).length;

function targetOf(steps: number, die: number): number | null {
  if (steps === yardSteps) {
    return die === dieSides ? 0 : null;
  }
  const target = steps + die;
  return target <= homeSteps ? target : null;
}

// Each token that the roll can move, with the steps it would reach.
export function legalMoves(match: Match): Map<number, number> {
  const { consecutiveSixes, lastDieValue: die } = match;
  const moves = new Map<number, number>();
  if (die === null || consecutiveSixes >= sixesToForfeit) {
    return moves;
  }
  for (const [token, steps] of activeSeat(match).tokens.entries()) {
    const target = targetOf(steps, die);
    if (target !== null) {
      moves.set(token, target);
    }
  }
  return moves;
}

// What the roll leads to. Null before a roll.
export function outcomeOf(match: Match): RollOutcome | null {
  if (match.lastDieValue === null) {
    return null;
  }
  if (match.consecutiveSixes === sixesToForfeit) {
    return 'threeSixes';
  }
  return legalMoves(match).size === 0 ? 'noMoves' : 'canMove';
}

// The turn stays even when nothing can move, so that roll is saved until it was shown.
export function rollDie(match: Match, die: number): Match {
  const isSix = die === dieSides;
  return {
    ...match,
    consecutiveSixes: isSix ? match.consecutiveSixes + 1 : 0,
    lastDieValue: die,
    seats: match.seats.map((seat, index) =>
      isSix && index === match.activeSeatIndex
        ? { ...seat, sixes: seat.sixes + 1 }
        : seat,
    ),
  };
}

// The next seat still playing, with no roll yet.
export function passTurn(match: Match): Match {
  const { activeSeatIndex, seats } = match;
  const next = [...seats.keys()]
    .map((offset) => (activeSeatIndex + offset + 1) % seats.length)
    .find((index) => seats[index]?.rank === null);
  return {
    ...match,
    activeSeatIndex: next ?? activeSeatIndex,
    consecutiveSixes: 0,
    lastDieValue: null,
  };
}

// Moves a token of [legalMoves], with all that follows: captures, places and whose roll is next.
export function moveToken(match: Match, token: number): Match {
  const target = legalMoves(match).get(token);
  if (target === undefined) {
    throw new Error(`token ${token} cannot move`);
  }
  const mover = activeSeat(match);
  const cell = cellAt(mover.color, target);
  const captureCell = cell === null || isSafeCell(cell) ? null : cell;
  const isCaptured = (color: SeatColor, steps: number) =>
    captureCell !== null &&
    color !== mover.color &&
    cellAt(color, steps) === captureCell;
  const captured = match.seats.flatMap((seat) =>
    seat.tokens.filter((steps) => isCaptured(seat.color, steps)),
  ).length;
  const tokens = mover.tokens.with(token, target);
  const hasFinished = tokens.every((steps) => steps === homeSteps);
  let seats = match.seats.map((seat) =>
    seat.color === mover.color
      ? {
          ...seat,
          captures: seat.captures + captured,
          rank: hasFinished ? finishedIn(match.seats) + 1 : null,
          tokens,
        }
      : {
          ...seat,
          tokens: seat.tokens.map((steps) =>
            isCaptured(seat.color, steps) ? yardSteps : steps,
          ),
        },
  );
  // One player left: the last place is theirs and the match is over.
  if (finishedIn(seats) === seats.length - 1) {
    seats = seats.map((seat) => ({ ...seat, rank: seat.rank ?? seats.length }));
  }
  const moved = { ...match, lastDieValue: null, seats };
  const hasBonusRoll =
    !hasFinished &&
    (match.lastDieValue === dieSides || captured > 0 || target === homeSteps);
  return hasBonusRoll || isOver(moved) ? moved : passTurn(moved);
}

// For a player who left or was removed.
export const giveSeatToBot = (
  match: Match,
  color: SeatColor,
  botName: string,
): Match => ({
  ...match,
  seats: match.seats.map((seat) =>
    seat.color === color
      ? { ...seat, displayName: botName, type: 'BOT' }
      : seat,
  ),
});
