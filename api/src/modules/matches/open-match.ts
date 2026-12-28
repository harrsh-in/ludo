import type { Database } from '../../db';

import { and, eq, isNull, ne } from 'drizzle-orm';

import { matches, matchPlayers, players } from '../../db/schemas';
import { AppError } from '../../lib/errors';

// The records of the matches a person is in.
export const joinedBy = (playerId: string) =>
  and(eq(matchPlayers.playerId, playerId), isNull(matchPlayers.removedAt));

// The lobby or running match of a person, as one person has only one.
export async function openMatchId(
  database: Database,
  playerId: string,
): Promise<string | null> {
  const [found] = await database
    .select({ id: matches.id })
    .from(matchPlayers)
    .innerJoin(matches, eq(matches.id, matchPlayers.matchId))
    .where(and(joinedBy(playerId), ne(matches.status, 'finished')));
  return found?.id ?? null;
}

// For a transaction that puts a person in a match. It locks the person first, so two requests at once cannot both pass.
export async function requireNoOpenMatch(
  transaction: Database,
  playerId: string,
): Promise<void> {
  await transaction
    .select({ id: players.id })
    .from(players)
    .where(eq(players.id, playerId))
    .for('update');
  if ((await openMatchId(transaction, playerId)) !== null) {
    throw new AppError('IN_A_MATCH', 'You are already in a game', 409);
  }
}
