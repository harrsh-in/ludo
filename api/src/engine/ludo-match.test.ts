import { describe, expect, it } from 'vitest';

import { engineCases } from '../test/engine-cases';
import { matchOf } from '../test/matches';
import { seatColors } from './board';
import {
  activeSeat,
  giveSeatToBot,
  legalMoves,
  moveToken,
  outcomeOf,
  passTurn,
  rollDie,
  startMatch,
} from './ludo-match';

describe('the cases of the app', () => {
  it.each(engineCases.cases)('$name', ({ match: start, steps }) => {
    let match = start;
    for (const step of steps) {
      const rolled = rollDie(match, step.die);
      expect(outcomeOf(rolled)).toBe(step.outcome);
      expect(Object.fromEntries(legalMoves(rolled))).toEqual(step.legalMoves);
      match =
        step.token === null ? passTurn(rolled) : moveToken(rolled, step.token);
      // The long games save the match only now and then.
      if (step.after !== undefined) {
        expect(match).toEqual(step.after);
      }
    }
  });
});

describe('startMatch', () => {
  it('seats the players in turn order, and anyone may be first', () => {
    const players = matchOf().seats.toReversed();
    const first = new Set<string>();
    for (let attempt = 0; attempt < 200; attempt++) {
      const match = startMatch(players);
      expect(match).toEqual({
        ...matchOf(),
        activeSeatIndex: match.activeSeatIndex,
      });
      first.add(activeSeat(match).color);
    }
    expect(first.size).toBe(seatColors.length);
  });
});

it('refuses a token that cannot move', () => {
  expect(() => moveToken(rollDie(matchOf(), 6), 4)).toThrow('cannot move');
});

it('gives a seat to a bot with all it holds', () => {
  const tokens = { GREEN: [3, -1, -1, -1] };
  const { seats } = giveSeatToBot(matchOf({ tokens }), 'GREEN', 'Navya');

  expect(seats[1]).toEqual({
    ...matchOf({ tokens }).seats[1],
    displayName: 'Navya',
    type: 'BOT',
  });
  expect(seats.map((seat) => seat.type)).toEqual([
    'HUMAN',
    'BOT',
    'HUMAN',
    'HUMAN',
  ]);
});
