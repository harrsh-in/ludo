import { randomInt } from 'node:crypto';

import { dieSides } from './board';

// The one source of randomness of a match (docs/LUDO_RULES.md sections 3 and 8). The upper end of `randomInt` is not included.
export const rollDie = () => randomInt(1, dieSides + 1);

// A wait that never settles into a rhythm, in milliseconds, both ends included.
export const delay = ([min, max]: readonly [number, number]) =>
  randomInt(min, max + 1);

// Every choice has the same chance, wherever it is in the list: it is mixed first and then picked from (rules section 8).
export function pickOne<Choice>(choices: Iterable<Choice>): Choice {
  const mixed: Choice[] = [];
  for (const choice of choices) {
    mixed.splice(randomInt(mixed.length + 1), 0, choice);
  }
  const picked = mixed[randomInt(mixed.length)];
  if (picked === undefined) {
    throw new Error('nothing to pick from');
  }
  return picked;
}
