// Pure Ludo rules engine. The spec is packages/rules/README.md and docs/product/rules.md; the shared fixtures in packages/rules/fixtures are the contract. No timing, randomness or I/O: dice are injected and a missed window is an `expire` command.

export const RULES_VERSION = 1;

export const BOARD = {
  seats: 4,
  tokensPerSeat: 4,
  trackLength: 52,
  startSquares: [0, 13, 26, 39],
  starSquares: [8, 21, 34, 47],
  lastTrackStep: 50,
  homeColumnLength: 5,
  yard: -1,
  home: 56,
} as const;

const MAX_MISSED = 5;
const MAX_SIXES = 3;

export type SeatKind = 'human' | 'bot';
export type SeatStatus = 'playing' | 'finished' | 'quit';
export type Phase = 'roll' | 'move' | 'ended';

export interface Seat {
  kind: SeatKind;
  status: SeatStatus;
  missed: number;
  tokens: number[];
}

export interface GameState {
  turn: number;
  phase: Phase;
  die: number;
  sixes: number;
  seats: Seat[];
  finishOrder: number[];
  quitOrder: number[];
  places: number[];
}

export type Command =
  | { type: 'roll'; seat: number; die: number }
  | { type: 'move'; seat: number; token: number }
  | { type: 'expire'; seat: number }
  | { type: 'leave'; seat: number };

export type Action = { type: 'roll'; seat: number } | { type: 'move'; seat: number; token: number };

export type RejectReason = 'not_your_turn' | 'wrong_phase' | 'illegal_move' | 'not_playing' | 'game_over';

export type ApplyResult = { ok: true; state: GameState } | { ok: false; reject: RejectReason };

/** Board square of a token position, or null when the token is not on the shared track. */
export function boardSquare(seat: number, position: number): number | null {
  if (position < 0 || position > BOARD.lastTrackStep) return null;
  return (BOARD.startSquares[seat]! + position) % BOARD.trackLength;
}

/** Whether a board square is a start or star square. */
export function isSafeSquare(square: number): boolean {
  return (BOARD.startSquares as readonly number[]).includes(square) || (BOARD.starSquares as readonly number[]).includes(square);
}

/** Position after moving by `die`, or null when the move is not legal. */
function target(position: number, die: number): number | null {
  if (position === BOARD.yard) return die === 6 ? 0 : null;
  if (position === BOARD.home) return null;
  const next = position + die;
  return next <= BOARD.home ? next : null;
}

/** Legal actions in canonical order: by seat, roll before move, then by token. */
export function legalActions(state: GameState): Action[] {
  if (state.phase === 'ended') return [];
  const seat = state.turn;
  if (state.seats[seat]?.status !== 'playing') return [];
  if (state.phase === 'roll') return [{ type: 'roll', seat }];
  const actions: Action[] = [];
  state.seats[seat].tokens.forEach((position, token) => {
    if (target(position, state.die) !== null) actions.push({ type: 'move', seat, token });
  });
  return actions;
}

function clone(state: GameState): GameState {
  return {
    ...state,
    seats: state.seats.map((seat) => ({ ...seat, tokens: [...seat.tokens] })),
    finishOrder: [...state.finishOrder],
    quitOrder: [...state.quitOrder],
    places: [...state.places],
  };
}

function seatAt(state: GameState, seat: number): Seat {
  const value = state.seats[seat];
  if (!value) throw new RangeError(`no seat ${seat}`);
  return value;
}

function passTurn(state: GameState): void {
  state.phase = 'roll';
  state.die = 0;
  state.sixes = 0;
  for (let step = 1; step <= BOARD.seats; step++) {
    const next = (state.turn + step) % BOARD.seats;
    if (seatAt(state, next).status === 'playing') {
      state.turn = next;
      return;
    }
  }
}

function progress(seat: Seat): number {
  return seat.tokens.reduce((sum, position) => sum + position, 0);
}

/** Ends the game when at most one seat or no human is still playing. Returns whether it ended. */
function checkEnd(state: GameState): boolean {
  const playing = state.seats.flatMap((seat, index) => (seat.status === 'playing' ? [index] : []));
  const humanPlaying = playing.some((index) => seatAt(state, index).kind === 'human');
  if (playing.length > 1 && humanPlaying) return false;
  const ranked = [...playing].sort((a, b) => progress(seatAt(state, b)) - progress(seatAt(state, a)) || a - b);
  state.phase = 'ended';
  state.die = 0;
  state.sixes = 0;
  state.places = [...state.finishOrder, ...ranked, ...[...state.quitOrder].reverse()];
  return true;
}

function quit(state: GameState, seat: number): void {
  const value = seatAt(state, seat);
  value.status = 'quit';
  value.tokens = [];
  state.quitOrder.push(seat);
  if (checkEnd(state)) return;
  if (state.turn === seat) passTurn(state);
}

function roll(state: GameState, seat: number, die: number): void {
  seatAt(state, seat).missed = 0;
  state.sixes = die === 6 ? state.sixes + 1 : 0;
  if (state.sixes === MAX_SIXES) {
    passTurn(state);
    return;
  }
  state.phase = 'move';
  state.die = die;
  if (legalActions(state).length > 0) return;
  if (die === 6) {
    state.phase = 'roll';
    state.die = 0;
  } else {
    passTurn(state);
  }
}

function move(state: GameState, seat: number, token: number): void {
  const mover = seatAt(state, seat);
  const die = state.die;
  const next = target(mover.tokens[token]!, die)!;
  mover.missed = 0;
  mover.tokens[token] = next;

  const square = boardSquare(seat, next);
  if (square !== null && !isSafeSquare(square)) {
    state.seats.forEach((other, index) => {
      if (index === seat) return;
      const here = other.tokens.flatMap((position, t) => (boardSquare(index, position) === square ? [t] : []));
      if (here.length === 1) other.tokens[here[0]!] = BOARD.yard;
      else if (here.length > 1) mover.tokens[token] = BOARD.yard;
    });
  }

  if (mover.tokens.every((position) => position === BOARD.home)) {
    mover.status = 'finished';
    state.finishOrder.push(seat);
    if (!checkEnd(state)) passTurn(state);
    return;
  }
  if (die === 6) {
    state.phase = 'roll';
    state.die = 0;
  } else {
    passTurn(state);
  }
}

function expire(state: GameState, seat: number): void {
  const value = seatAt(state, seat);
  value.missed += 1;
  if (value.missed >= MAX_MISSED) quit(state, seat);
  else passTurn(state);
}

function check(state: GameState, command: Command): RejectReason | null {
  if (state.phase === 'ended') return 'game_over';
  if (seatAt(state, command.seat).status !== 'playing') return 'not_playing';
  if (command.type === 'leave') return null;
  if (command.seat !== state.turn) return 'not_your_turn';
  if (command.type === 'roll' && state.phase !== 'roll') return 'wrong_phase';
  if (command.type === 'move') {
    if (state.phase !== 'move') return 'wrong_phase';
    const position = seatAt(state, command.seat).tokens[command.token];
    if (position === undefined || target(position, state.die) === null) return 'illegal_move';
  }
  return null;
}

/** Applies a command. Never mutates the input state. */
export function apply(state: GameState, command: Command): ApplyResult {
  if (command.type === 'roll' && !(Number.isInteger(command.die) && command.die >= 1 && command.die <= 6)) {
    throw new RangeError(`die must be 1-6, got ${command.die}`);
  }
  const reject = check(state, command);
  if (reject) return { ok: false, reject };
  const next = clone(state);
  switch (command.type) {
    case 'roll':
      roll(next, command.seat, command.die);
      break;
    case 'move':
      move(next, command.seat, command.token);
      break;
    case 'expire':
      expire(next, command.seat);
      break;
    case 'leave':
      quit(next, command.seat);
      break;
  }
  return { ok: true, state: next };
}
