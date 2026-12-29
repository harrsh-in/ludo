import type { Database } from '../../db';
import type { Player } from '../players/player';
import type { LiveMatches } from './live-matches';

import { eq } from 'drizzle-orm';

import { matches, matchPlayers } from '../../db/schemas';
import { codeNotFound } from './live-match';
import { drawCode } from './match-code';
import { openMatch, requireNoOpenMatch } from './open-match';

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

// The lobby or running match of a person, or undefined.
export async function openLiveMatch(
  database: Database,
  liveMatches: LiveMatches,
  playerId: string,
) {
  const found = await openMatch(database, playerId);
  return found && liveMatches.find(found.matchId);
}

// The open match of a person, as their Home shows it.
export async function currentMatch(database: Database, playerId: string) {
  const found = await openMatch(database, playerId);
  return found
    ? {
        isHost: found.hostId === playerId,
        isStarted: found.status !== 'lobby',
        matchId: found.matchId,
      }
    : { matchId: null };
}

// Gives up the seat for good. With no open match there is nothing to do.
export async function leaveMatch(
  database: Database,
  liveMatches: LiveMatches,
  playerId: string,
): Promise<void> {
  const match = await openLiveMatch(database, liveMatches, playerId);
  await match?.leave(playerId);
}
