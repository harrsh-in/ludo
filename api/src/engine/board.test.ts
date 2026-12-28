import { expect, it } from 'vitest';

import { cellAt, isSafeCell, trackLength } from './board';

it('has a safe square at each start and star', () => {
  const cells = [...Array.from({ length: trackLength }).keys()];

  expect(cells.filter(isSafeCell)).toEqual([0, 8, 13, 21, 26, 34, 39, 47]);
});

it('gives the shared square of a token, and none off the track', () => {
  expect(cellAt('GREEN', 0)).toBe(13);
  expect(cellAt('BLUE', 20)).toBe(7);
  expect([-1, 51, 56].map((steps) => cellAt('RED', steps))).toEqual([
    null,
    null,
    null,
  ]);
});
