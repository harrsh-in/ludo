import type { SeatColor } from '../engine/board';
import type { Match } from '../engine/ludo-match';

import { seatColors } from '../engine/board';
import { inYard } from '../engine/ludo-match';

const names = {
  BLUE: 'Navya',
  GREEN: 'Rohan',
  RED: 'Kabir',
  YELLOW: 'Kiara',
} as const;

// Every token not named is in its yard.
export function matchOf({
  bots = [],
  consecutiveSixes = 0,
  die = null,
  ranks = {},
  tokens = {},
}: {
  bots?: readonly SeatColor[];
  consecutiveSixes?: number;
  die?: number | null;
  ranks?: Partial<Record<SeatColor, number>>;
  tokens?: Partial<Record<SeatColor, readonly number[]>>;
} = {}): Match {
  return {
    activeSeatIndex: 0,
    consecutiveSixes,
    lastDieValue: die,
    schemaVersion: 1,
    seats: seatColors.map((color) => ({
      captures: 0,
      color,
      displayName: names[color],
      rank: ranks[color] ?? null,
      sixes: 0,
      tokens: tokens[color] ?? inYard,
      type: bots.includes(color) ? 'BOT' : 'HUMAN',
    })),
  };
}
