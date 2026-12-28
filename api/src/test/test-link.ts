import type { Link } from '../modules/matches/connections';
import type { ServerMessage } from '../modules/matches/match-messages';

// A socket that keeps what it is told.
export function testLink() {
  const messages: ServerMessage[] = [];
  const closedWith: number[] = [];
  return {
    close: (code) => {
      closedWith.push(code);
    },
    closedWith,
    messages,
    send: (message) => {
      messages.push(message);
    },
  } satisfies Link & Record<string, unknown>;
}
