import type { Database } from '../db';
import type { LiveMatches } from '../modules/matches/live-matches';
import type { FastifyInstance } from 'fastify';

import { drizzle } from 'drizzle-orm/pglite';

import { buildApp } from '../app';
import { databaseOptions } from '../db';
import { createLiveMatches } from '../modules/matches/live-matches';
import { testLogger } from './test-logger';

// The default database has no connection, so only a test that reaches it has to make one.
export function buildTestApp(
  database: Database = drizzle.mock(databaseOptions),
): { app: FastifyInstance; liveMatches: LiveMatches } {
  const liveMatches = createLiveMatches(database, testLogger);
  return {
    app: buildApp({
      database,
      liveMatches,
      pingRedis: async () => Promise.resolve(),
      logger: testLogger,
    }),
    liveMatches,
  };
}
