import { expect, it } from 'vitest';

import { delay, pickOne, rollDie } from './secure-random';

// Draws 12000 times and checks that each of [expected] comes up about as often as the others.
function expectEven(draw: () => number, expected: number[]) {
  const counts = new Map<number, number>();
  for (let attempt = 0; attempt < 12_000; attempt++) {
    const drawn = draw();
    counts.set(drawn, (counts.get(drawn) ?? 0) + 1);
  }
  expect([...counts.keys()].toSorted((low, high) => low - high)).toEqual(
    expected,
  );
  const share = 12_000 / expected.length;
  for (const count of counts.values()) {
    expect(Math.abs(count - share)).toBeLessThan(share * 0.15);
  }
}

// Case 12 of docs/LUDO_RULES.md section 10.
it('gives every face and every choice the same chance', () => {
  expectEven(rollDie, [1, 2, 3, 4, 5, 6]);
  expectEven(() => pickOne([0, 1, 2, 3]), [0, 1, 2, 3]);
});

it('draws a wait with both ends included', () => {
  expectEven(() => delay([7, 9]), [7, 8, 9]);
});

it('refuses to pick from nothing', () => {
  expect(() => pickOne([])).toThrow(RangeError);
});
