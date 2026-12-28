import type { Seat } from '../../engine/ludo-match';
import type { Person } from './live-match';

import { seatColors } from '../../engine/board';
import { freeBotName } from '../../engine/bot-names';

// Colors in turn order, then those with none yet.
const turnOf = ({ color }: Person) =>
  color === null ? seatColors.length : seatColors.indexOf(color);

// The next one online after [playerId] in turn order, or the next one at all.
export function personAfter(
  people: readonly Person[],
  playerId: string,
  isOnline: (playerId: string) => boolean,
): string | undefined {
  const order = people.toSorted(
    (first, second) => turnOf(first) - turnOf(second),
  );
  const index = order.findIndex((person) => person.playerId === playerId);
  const following = [...order.slice(index + 1), ...order.slice(0, index)];
  const next =
    following.find((person) => isOnline(person.playerId)) ?? following[0];
  return next?.playerId;
}

// The four seats as a match starts: each person at their color, and bots at the others.
export function seatsFor(
  people: readonly Person[],
): Pick<Seat, 'color' | 'displayName' | 'type'>[] {
  const taken = people.map((person) => person.name);
  return seatColors.map((color) => {
    const person = people.find((other) => other.color === color);
    if (person) {
      return { color, displayName: person.name, type: 'HUMAN' };
    }
    const botName = freeBotName(taken);
    taken.push(botName);
    return { color, displayName: botName, type: 'BOT' };
  });
}
