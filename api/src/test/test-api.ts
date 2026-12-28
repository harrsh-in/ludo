import type { Player } from '../modules/players/player';
import type { PlayGamesClient } from '../modules/sessions/play-games';
import type { InjectOptions } from 'fastify';

import { buildTestApp } from './build-test-app';
import { createTestDatabase } from './test-database';

type Call = Pick<InjectOptions, 'method' | 'payload' | 'url'> & {
  headers?: Record<string, string>;
  remoteAddress?: string;
  token?: string;
};

export interface Guest {
  // Each person has their own address, so the limits of one do not count for another.
  remoteAddress: string;
  player: Player;
  token: string;
}

// The app on a database of its own, called as the game calls it.
export async function createTestApi(playGames?: PlayGamesClient) {
  const { client, database } = await createTestDatabase();
  const { app, liveMatches } = buildTestApp({ database, playGames });
  let guests = 0;

  const call = async ({ headers, token, ...options }: Call) =>
    app.inject({
      ...options,
      headers: {
        'x-ludo-protocol': '1',
        ...(token !== undefined && { authorization: `Bearer ${token}` }),
        ...headers,
      },
    });

  return {
    app,
    call,
    client,
    database,
    liveMatches,
    async signUp(name = 'Kabir'): Promise<Guest> {
      guests += 1;
      const remoteAddress = `10.0.0.${guests}`;
      const response = await call({
        method: 'POST',
        payload: { name },
        remoteAddress,
        url: '/players',
      });
      return {
        ...response.json<Omit<Guest, 'remoteAddress'>>(),
        remoteAddress,
      };
    },
    async close() {
      await app.close();
      await client.close();
    },
  };
}
