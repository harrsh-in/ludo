// What phone and server say to each other on the socket of a match (docs/ONLINE.md).
import type { SeatColor } from '../../engine/board';
import type { Turn } from '../../engine/turn';

import { z } from 'zod';

import { seatColors } from '../../engine/board';

export const closeCodes = {
  restarting: 1012,
  tooManyMessages: 1008,
  replaced: 4001,
  removed: 4002,
  left: 4003,
  signedOut: 4004,
} as const;

const version = z.int();

export const clientMessage = z.discriminatedUnion('type', [
  z.object({ type: z.literal('pickColor'), color: z.enum(seatColors) }),
  z.object({ type: z.literal('start') }),
  z.object({ type: z.literal('roll'), version }),
  z.object({
    type: z.literal('move'),
    version,
    token: z.int().min(0).max(3),
  }),
  z.object({ type: z.literal('removePlayer'), playerId: z.uuid() }),
  z.object({ type: z.literal('leave') }),
  z.object({ type: z.literal('playAgain') }),
]);

export type ClientMessage = z.infer<typeof clientMessage>;

export interface PersonView {
  color: SeatColor | null;
  isOnline: boolean;
  name: string;
  playerId: string;
}

export type ServerMessage =
  | {
      code: string | null;
      hostId: string;
      people: PersonView[];
      type: 'lobby';
    }
  | (Omit<Turn, 'waitMs'> & {
      hostId: string;
      people: PersonView[];
      // What is left of the 20 seconds, while a tap is waited for.
      timeLeftMs: number | null;
      type: 'turn';
      version: number;
      // What is left of this step, or null while it waits for a tap.
      waitMs: number | null;
    })
  | { code: string; message: string; type: 'error' };
