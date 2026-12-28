import type { Turn } from './turn';

import { describe, expect, it } from 'vitest';

import { matchOf } from '../test/matches';
import { seatColors } from './board';
import { activeSeat, startMatch } from './ludo-match';
import { nextTurn, resumeTurn, startMove, startRoll } from './turn';

const between = (turn: Turn, min: number, max: number) => {
  expect(turn.waitMs).toBeGreaterThanOrEqual(min);
  expect(turn.waitMs).toBeLessThanOrEqual(max);
};

// A person whose die is open, who then rolls [die] and sees it land.
function rolled(turn: Turn, die: number): Turn {
  const rolling = startRoll(nextTurn(turn), () => die);
  between(rolling, 700, 900);
  return nextTurn(rolling);
}

describe('a person', () => {
  it('gets the die after the word on screen', () => {
    const turn = resumeTurn(matchOf());

    expect(turn).toMatchObject({ phase: 'waitingForRoll', waitMs: 500 });
    expect(nextTurn(turn)).toMatchObject({
      phase: 'waitingForRoll',
      waitMs: null,
    });
  });

  it.each([
    { die: 3, match: matchOf(), waitMs: 1200 },
    { die: 6, match: matchOf({ consecutiveSixes: 2 }), waitMs: 1500 },
  ])(
    'sees a $die that moves nothing, then the turn passes',
    ({ die, match, waitMs }) => {
      const turn = rolled(resumeTurn(match), die);
      expect(turn).toMatchObject({ phase: 'checkingMoves', waitMs });

      const passed = nextTurn(turn);
      expect(passed).toMatchObject({ die, phase: 'waitingForRoll' });
      expect(activeSeat(passed.match).color).toBe('GREEN');
    },
  );

  it('has a single move made for them', () => {
    const match = matchOf({ tokens: { RED: [10, -1, -1, -1] } });
    const turn = rolled(resumeTurn(match), 2);
    expect(turn).toMatchObject({ phase: 'checkingMoves', waitMs: 350 });

    const moving = nextTurn(turn);
    // Two squares, and the board still shows the token where it was.
    expect(moving).toMatchObject({ phase: 'moving', token: 0, waitMs: 300 });
    expect(activeSeat(moving.match).tokens[0]).toBe(10);

    const passed = nextTurn(moving);
    expect(passed.match.seats[0]?.tokens[0]).toBe(12);
    expect(activeSeat(passed.match).color).toBe('GREEN');
  });

  it('is waited for when two tokens can move', () => {
    const match = matchOf({ tokens: { RED: [10, 20, -1, -1] } });
    const turn = rolled(resumeTurn(match), 2);

    expect(turn).toMatchObject({ phase: 'waitingForToken', waitMs: null });
    expect(startMove(turn, 1).token).toBe(1);
  });
});

describe('a bot', () => {
  it('plays by itself, and leaving the yard is one step', () => {
    const turn = resumeTurn(matchOf({ bots: ['RED'] }));
    between(turn, 800, 1200);

    const choosing = nextTurn(nextTurn(turn, () => 6));
    expect(choosing.phase).toBe('waitingForToken');
    between(choosing, 350, 900);

    const moving = nextTurn(choosing);
    expect(moving).toMatchObject({ phase: 'moving', waitMs: 150 });

    // A 6 gives one more roll.
    const again = nextTurn(moving);
    expect(again.phase).toBe('waitingForRoll');
    expect(activeSeat(again.match).color).toBe('RED');
  });

  it('waits before its only move too', () => {
    const match = matchOf({
      bots: ['RED'],
      tokens: { RED: [10, -1, -1, -1] },
    });
    const turn = nextTurn(nextTurn(resumeTurn(match), () => 2));

    expect(turn.phase).toBe('checkingMoves');
    between(turn, 350, 900);
    expect(nextTurn(turn).phase).toBe('moving');
  });

  it('plays for a person until the turn passes', () => {
    let turn: Turn = { ...resumeTurn(matchOf()), isBotPlaying: true };
    // Roll a 6, choose, move, and wait for the bonus roll.
    for (let step = 0; step < 4; step++) {
      turn = nextTurn(turn, () => 6);
    }
    expect(turn).toMatchObject({ isBotPlaying: true, phase: 'waitingForRoll' });

    while (activeSeat(turn.match).color === 'RED') {
      turn = nextTurn(turn, () => 5);
    }
    expect(turn).toMatchObject({ isBotPlaying: false, waitMs: 500 });
  });
});

it.each([
  { die: 6, phase: 'waitingForToken', tokens: undefined },
  { die: 2, phase: 'checkingMoves', tokens: { RED: [10, -1, -1, -1] } },
  { die: 5, phase: 'checkingMoves', tokens: undefined },
])('plays a saved $die and does not roll again', ({ die, phase, tokens }) => {
  const match = matchOf({ die, ...(tokens && { tokens }) });

  expect(resumeTurn(match)).toMatchObject({ die, match, phase });
});

it('ends when the last token is Home', () => {
  const home = [56, 56, 56, 56];
  const match = matchOf({
    ranks: { GREEN: 1, YELLOW: 2 },
    tokens: { GREEN: home, RED: [55, 56, 56, 56], YELLOW: home },
  });
  const over = nextTurn(nextTurn(rolled(resumeTurn(match), 1)));

  expect(over).toMatchObject({ phase: 'gameOver', waitMs: null });
});

it('ends random full games with places 1 to 4', () => {
  for (let game = 0; game < 50; game++) {
    const bots = matchOf({ bots: seatColors }).seats;
    let turn = resumeTurn(startMatch(bots));
    for (let step = 0; step < 50_000 && turn.phase !== 'gameOver'; step++) {
      turn = nextTurn(turn);
    }
    expect(new Set(turn.match.seats.map((seat) => seat.rank))).toEqual(
      new Set([1, 2, 3, 4]),
    );
  }
});
