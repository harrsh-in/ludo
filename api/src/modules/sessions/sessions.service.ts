import type { Database } from '../../db';
import type { Player } from '../players/player';

import { createHash, randomBytes } from 'node:crypto';

import { eq } from 'drizzle-orm';

import { players, sessions } from '../../db/schemas';
import { toPlayer } from '../players/player';

export interface Session {
  player: Player;
}

// How often the last use of a session is written down.
const useWriteGapMs = 24 * 60 * 60 * 1000;

const hashOf = (token: string) =>
  createHash('sha256').update(token).digest('hex');

const drawToken = () => randomBytes(32).toString('base64url');

export async function createSession(
  database: Database,
  playerId: string,
): Promise<string> {
  const token = drawToken();
  await database
    .insert(sessions)
    .values({ playerId, tokenHash: hashOf(token) });
  return token;
}

export async function findSession(
  database: Database,
  token: string,
): Promise<Session | undefined> {
  const tokenHash = hashOf(token);
  const isThisSession = eq(sessions.tokenHash, tokenHash);
  const [found] = await database
    .select({ lastUsedAt: sessions.lastUsedAt, player: players })
    .from(sessions)
    .innerJoin(players, eq(players.id, sessions.playerId))
    .where(isThisSession);
  if (!found) {
    return undefined;
  }
  if (Date.now() - found.lastUsedAt.getTime() > useWriteGapMs) {
    await database
      .update(sessions)
      .set({ lastUsedAt: new Date() })
      .where(isThisSession);
  }
  return { player: toPlayer(found.player) };
}
