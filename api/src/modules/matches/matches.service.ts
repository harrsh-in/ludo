import type { Database } from '../../db';
import type { Player } from '../players/player';
import type { LiveMatches } from './live-matches';

import { randomInt } from 'node:crypto';

import { eq } from 'drizzle-orm';

import { matches, matchPlayers } from '../../db/schemas';
import { codeNotFound } from './live-match';
import { requireNoOpenMatch } from './open-match';

// Six digits, as text, as it can start with 0.
const drawCode = () => randomInt(0, 1_000_000).toString().padStart(6, '0');

// A code that another lobby has is drawn again.
async function insertMatch(
  database: Database,
  hostId: string,
  nextCode: () => string,
): Promise<string> {
  const [saved] = await database
    .insert(matches)
    .values({ code: nextCode(), hostId })
    .onConflictDoNothing({ target: matches.code })
    .returning({ id: matches.id });
  return saved ? saved.id : insertMatch(database, hostId, nextCode);
}

// A new lobby with its host in it.
export async function createMatch(
  database: Database,
  playerId: string,
  nextCode = drawCode,
): Promise<string> {
  return database.transaction(async (transaction) => {
    await requireNoOpenMatch(transaction, playerId);
    const matchId = await insertMatch(transaction, playerId, nextCode);
    await transaction.insert(matchPlayers).values({ matchId, playerId });
    return matchId;
  });
}

export async function joinMatch(
  database: Database,
  liveMatches: LiveMatches,
  player: Player,
  code: string,
): Promise<string> {
  const [found] = await database
    .select({ id: matches.id })
    .from(matches)
    .where(eq(matches.code, code));
  const match = found && (await liveMatches.find(found.id));
  if (!match) {
    throw codeNotFound();
  }
  await match.join(player, code);
  return match.id;
}
