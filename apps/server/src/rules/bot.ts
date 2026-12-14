// Bot move choice, rules B1–B7 in docs/product/rules.md. Scoring is specified in packages/rules/README.md and checked by the shared bot fixtures. A bot sees only the state, which holds the current die and the public board, never future dice.

import { apply, boardSquare, BOARD, isSafeSquare, legalActions, type GameState, type Seat } from './engine.js';

const CAPTURE = 50;
const HOME = 40;
const LEAVE_YARD = 25;
const SAFE_LANDING = 5;
const SENT_BACK = -100;
const THREAT_BASE = 20;
const GOOD_MARGIN = 8;
const OFF_BEST_CHANCE = 0.15;

export interface BotOption {
  token: number;
  score: number;
  captures: boolean;
  sentBack: boolean;
}

export interface BotChoices {
  best: number[];
  good: number[];
}

/** Whether an opponent can hit this seat's token with one roll. */
function isThreatened(seats: Seat[], seat: number, token: number): boolean {
  const position = seats[seat]!.tokens[token]!;
  const square = boardSquare(seat, position);
  if (square === null || isSafeSquare(square)) return false;
  const together = seats[seat]!.tokens.filter((other) => boardSquare(seat, other) === square).length;
  if (together > 1) return false;
  return seats.some(
    (other, index) =>
      index !== seat &&
      other.status === 'playing' &&
      other.tokens.some((theirs) => {
        const from = boardSquare(index, theirs);
        if (from === null) return false;
        const distance = (square - from + BOARD.trackLength) % BOARD.trackLength;
        return distance >= 1 && distance <= 6 && theirs + distance <= BOARD.lastTrackStep;
      }),
  );
}

function threatPenalty(seats: Seat[], seat: number): number {
  return seats[seat]!.tokens.reduce(
    (sum, position, token) => (isThreatened(seats, seat, token) ? sum + THREAT_BASE + Math.floor(position / 2) : sum),
    0,
  );
}

function yardCount(seat: Seat): number {
  return seat.tokens.filter((position) => position === BOARD.yard).length;
}

/** Scores every legal move of the seat to move, in token order. Empty outside a move phase. */
export function botOptions(state: GameState): BotOption[] {
  const seat = state.turn;
  return legalActions(state).flatMap((action) => {
    if (action.type !== 'move') return [];
    const result = apply(state, action);
    if (!result.ok) return [];
    const before = state.seats[seat]!.tokens[action.token]!;
    const after = result.state.seats[seat]!.tokens[action.token]!;
    const square = boardSquare(seat, after);
    const captures = state.seats.some((other, index) => index !== seat && yardCount(result.state.seats[index]!) > yardCount(other));
    const sentBack = before !== BOARD.yard && after === BOARD.yard;
    const safeLanding = (square !== null && isSafeSquare(square)) || (after > BOARD.lastTrackStep && after < BOARD.home);
    const score =
      (captures ? CAPTURE : 0) +
      (after === BOARD.home ? HOME : 0) +
      (before === BOARD.yard ? LEAVE_YARD : 0) +
      (safeLanding ? SAFE_LANDING : 0) +
      (sentBack ? SENT_BACK : 0) -
      threatPenalty(result.state.seats, seat) +
      Math.floor(Math.max(before, 0) / 10);
    return [{ token: action.token, score, captures, sentBack }];
  });
}

/** The best moves and the reasonable ones a person might also play (B7), as ascending token lists. */
export function botChoices(state: GameState): BotChoices {
  const options = botOptions(state);
  if (options.length === 0) return { best: [], good: [] };
  const top = Math.max(...options.map((option) => option.score));
  const best = options.filter((option) => option.score === top);
  const allSentBack = options.every((option) => option.sentBack);
  const bestCaptures = best.some((option) => option.captures);
  const good = options.filter(
    (option) => option.score >= top - GOOD_MARGIN && (allSentBack || !option.sentBack) && (!bestCaptures || option.captures),
  );
  return { best: best.map((option) => option.token), good: good.map((option) => option.token) };
}

/** Picks the bot's token, or null outside a move phase. `random` returns a number in [0, 1). */
export function chooseBotToken(state: GameState, random: () => number = Math.random): number | null {
  const { best, good } = botChoices(state);
  if (best.length === 0) return null;
  const others = good.filter((token) => !best.includes(token));
  const pool = others.length > 0 && random() < OFF_BEST_CHANCE ? others : best;
  return pool[Math.min(Math.floor(random() * pool.length), pool.length - 1)]!;
}
