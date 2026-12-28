import type { Database } from '../../db';

import { eq } from 'drizzle-orm';

import { matches, matchPlayers, players } from '../../db/schemas';
import { LiveMatch } from './live-match';

export interface LiveMatches {
  // Undefined for a match that does not exist.
  find: (matchId: string) => Promise<LiveMatch | undefined>;
}

async function load(
  database: Database,
  matchId: string,
  onDeleted: () => void,
): Promise<LiveMatch | undefined> {
  const [match] = await database
    .select()
    .from(matches)
    .where(eq(matches.id, matchId));
  if (!match) {
    return undefined;
  }
  const joined = await database
    .select({
      color: matchPlayers.color,
      name: players.name,
      playerId: players.id,
      removedAt: matchPlayers.removedAt,
    })
    .from(matchPlayers)
    .innerJoin(players, eq(players.id, matchPlayers.playerId))
    .where(eq(matchPlayers.matchId, matchId))
    .orderBy(matchPlayers.joinedAt);
  const { code, hostId, status, version } = match;
  return new LiveMatch(
    matchId,
    {
      code,
      hostId,
      people: joined
        .filter(({ removedAt }) => removedAt === null)
        .map(({ color, name, playerId }) => ({ color, name, playerId })),
      removedIds: joined
        .filter(({ removedAt }) => removedAt !== null)
        .map(({ playerId }) => playerId),
      status,
      version,
    },
    database,
    onDeleted,
  );
}

// The one LiveMatch of each match, loaded once even when two ask at the same time.
export function createLiveMatches(database: Database): LiveMatches {
  const loaded = new Map<string, Promise<LiveMatch | undefined>>();
  return {
    find: async (matchId) => {
      const known = loaded.get(matchId);
      if (known) {
        return known;
      }
      const forget = () => {
        loaded.delete(matchId);
      };
      const loading = load(database, matchId, forget);
      loaded.set(matchId, loading);
      // A match that is missing, or that failed to load, is looked up again the next time.
      void loading.then((match) => match ?? forget(), forget);
      return loading;
    },
  };
}
