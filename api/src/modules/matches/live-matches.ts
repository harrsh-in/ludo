import type { Database } from '../../db';
import type { LiveMatchContext } from './live-match';
import type { FastifyBaseLogger } from 'fastify';

import { eq } from 'drizzle-orm';

import { matches, matchPlayers, players } from '../../db/schemas';
import { resumeTurn } from '../../engine/turn';
import { LiveMatch } from './live-match';

export interface LiveMatches {
  // Undefined for a match that does not exist.
  find: (matchId: string) => Promise<LiveMatch | undefined>;
  // Closes the sockets that a session opened.
  signOut: (tokenHash: string) => Promise<void>;
  // Closes every socket, as the server stops.
  stop: () => Promise<void>;
}

async function load(
  matchId: string,
  context: LiveMatchContext,
): Promise<LiveMatch | undefined> {
  const { database } = context;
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
  const { code, hostId, state, status, version } = match;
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
      turn: state && resumeTurn(state),
      version,
    },
    context,
  );
}

// The one LiveMatch of each match, loaded once even when two ask at the same time.
export function createLiveMatches(
  database: Database,
  logger: FastifyBaseLogger,
): LiveMatches {
  const loaded = new Map<string, Promise<LiveMatch | undefined>>();
  const forEachLoaded = async (action: (match: LiveMatch) => unknown) => {
    await Promise.all(
      [...loaded.values()].map(async (loading) => {
        const match = await loading;
        if (match) {
          await action(match);
        }
      }),
    );
  };
  return {
    find: async (matchId) => {
      const known = loaded.get(matchId);
      if (known) {
        return known;
      }
      const forget = () => {
        loaded.delete(matchId);
      };
      const loading = load(matchId, { database, logger, onDeleted: forget });
      loaded.set(matchId, loading);
      // A match that is missing, or that failed to load, is looked up again the next time.
      void loading.then((match) => match ?? forget(), forget);
      return loading;
    },
    signOut: async (tokenHash) =>
      forEachLoaded((match) => {
        match.signOut(tokenHash);
      }),
    stop: async () => forEachLoaded(async (match) => match.stop()),
  };
}
