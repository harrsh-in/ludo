import type { Database } from '../../db';

import { and, eq, inArray, isNull, ne } from 'drizzle-orm';

import { matches, matchPlayers, players } from '../../db/schemas';
import { AppError } from '../../lib/errors';

// The records of the matches a person is in.
export const joinedBy = (...playerIds: string[]) =>
  and(
    inArray(matchPlayers.playerId, playerIds),
    isNull(matchPlayers.removedAt),
  );

// The lobby or running matches of these people.
const openMatchesOf = async (database: Database, playerIds: string[]) =>
  database
    .select({
      hostId: matches.hostId,
      matchId: matches.id,
      playerId: matchPlayers.playerId,
      status: matches.status,
    })
    .from(matchPlayers)
    .innerJoin(matches, eq(matches.id, matchPlayers.matchId))
    .where(and(joinedBy(...playerIds), ne(matches.status, 'finished')));

// One person has only one.
export async function openMatch(database: Database, playerId: string) {
  const [found] = await openMatchesOf(database, [playerId]);
  return found;
}

// For a transaction that puts people in a match: who of them has one already. It locks them first, always in one order, so two requests at once cannot both pass.
export async function lockedBusyPlayers(
  transaction: Database,
  playerIds: string[],
): Promise<string[]> {
  await transaction
    .select({ id: players.id })
    .from(players)
    .where(inArray(players.id, playerIds))
    .orderBy(players.id)
    .for('update');
  const busy = await openMatchesOf(transaction, playerIds);
  return busy.map(({ playerId }) => playerId);
}

export const inAMatch = () =>
  new AppError('IN_A_MATCH', 'You are already in a game', 409);

export async function requireNoOpenMatch(
  transaction: Database,
  playerId: string,
): Promise<void> {
  if ((await lockedBusyPlayers(transaction, [playerId])).length > 0) {
    throw inAMatch();
  }
}
