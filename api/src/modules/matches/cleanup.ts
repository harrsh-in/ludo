import type { Database } from '../../db';
import type { LiveMatches } from './live-matches';
import type { FastifyInstance } from 'fastify';

import { and, eq, gte, lt, notExists } from 'drizzle-orm';

import { matches, players, sessions } from '../../db/schemas';
import { deletePlayer } from '../players/players.service';

const everyMs = 60 * 60 * 1000;
const matchIdleMs = 24 * 60 * 60 * 1000;
const profileIdleMonths = 12;

// Deletes what is no longer used: matches left alone, and profiles nobody signed in with.
export async function cleanUp(
  database: Database,
  liveMatches: LiveMatches,
): Promise<void> {
  const idleSince = new Date(Date.now() - matchIdleMs);
  const idle = await database
    .select({ id: matches.id })
    .from(matches)
    .where(lt(matches.lastActiveAt, idleSince));
  await Promise.all(
    idle.map(async ({ id }) => {
      const match = await liveMatches.find(id);
      await match?.expire(idleSince);
    }),
  );

  const unusedSince = new Date();
  unusedSince.setMonth(unusedSince.getMonth() - profileIdleMonths);
  const unused = await database
    .select({ id: players.id })
    .from(players)
    .where(
      notExists(
        database
          .select()
          .from(sessions)
          .where(
            and(
              eq(sessions.playerId, players.id),
              gte(sessions.lastUsedAt, unusedSince),
            ),
          ),
      ),
    );
  await Promise.all(
    unused.map(async ({ id }) => deletePlayer(database, liveMatches, id)),
  );
}

// Cleans up as the server starts, then each hour.
export function scheduleCleanup(
  app: FastifyInstance,
  database: Database,
  liveMatches: LiveMatches,
): void {
  const run = async () => {
    try {
      await cleanUp(database, liveMatches);
    } catch (error) {
      app.log.error({ error }, 'The cleanup failed');
    }
  };
  let timer: NodeJS.Timeout | undefined;
  app.addHook('onReady', (done) => {
    void run();
    timer = setInterval(() => void run(), everyMs);
    done();
  });
  app.addHook('onClose', (_instance, done) => {
    clearInterval(timer);
    done();
  });
}
