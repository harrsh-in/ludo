import type { Database } from '../../db';
import type { LiveMatches } from '../matches/live-matches';
import type { Player } from './player';

import { eq } from 'drizzle-orm';

import { savedRecord } from '../../db/saved-record';
import { matchPlayers, players } from '../../db/schemas';
import { closeCodes } from '../matches/match-messages';
import { joinedBy, openMatchId } from '../matches/open-match';
import { createSession } from '../sessions/sessions.service';
import { toPlayer } from './player';

// A new profile, signed in. A guest, unless it is of a Play Games player.
export async function createPlayer(
  database: Database,
  name: string,
  playGamesId?: string,
): Promise<{ player: Player; token: string }> {
  return database.transaction(async (transaction) => {
    const player = toPlayer(
      savedRecord(
        await transaction
          .insert(players)
          .values({ name, playGamesId })
          .returning(),
      ),
    );
    return { player, token: await createSession(transaction, player.id) };
  });
}

export async function renamePlayer(
  database: Database,
  liveMatches: LiveMatches,
  playerId: string,
  name: string,
): Promise<Player> {
  const saved = savedRecord(
    await database
      .update(players)
      .set({ name })
      .where(eq(players.id, playerId))
      .returning(),
  );
  const matchId = await openMatchId(database, playerId);
  if (matchId !== null) {
    const match = await liveMatches.find(matchId);
    await match?.rename(playerId, name);
  }
  return toPlayer(saved);
}

// Leaves every match first, so each one gets a new host or goes away.
export async function deletePlayer(
  database: Database,
  liveMatches: LiveMatches,
  playerId: string,
): Promise<void> {
  const joined = await database
    .select({ matchId: matchPlayers.matchId })
    .from(matchPlayers)
    .where(joinedBy(playerId));
  await Promise.all(
    joined.map(async ({ matchId }) => {
      const match = await liveMatches.find(matchId);
      await match?.leave(playerId, closeCodes.signedOut);
    }),
  );
  await database.delete(players).where(eq(players.id, playerId));
}
