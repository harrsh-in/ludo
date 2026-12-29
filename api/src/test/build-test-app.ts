import type { Database } from '../db';
import type { DecodeToken } from '../modules/integrity/google-decoder';
import type { LiveMatches } from '../modules/matches/live-matches';
import type { PlayGamesClient } from '../modules/sessions/play-games';
import type { FastifyInstance } from 'fastify';
import type { Redis } from 'ioredis';

import { drizzle } from 'drizzle-orm/pglite';

import { buildApp } from '../app';
import { databaseOptions } from '../db';
import { createLiveMatches } from '../modules/matches/live-matches';
import { testLogger } from './test-logger';

interface TestDependencies {
  database?: Database;
  playGames?: PlayGamesClient | undefined;
  rateLimitRedis?: Redis;
  decodeToken?: DecodeToken;
}

// The default database has no connection, so only a test that reaches it has to make one. With no Redis the limits are counted in memory.
export function buildTestApp({
  database = drizzle.mock(databaseOptions),
  playGames,
  rateLimitRedis,
  decodeToken,
}: TestDependencies = {}): { app: FastifyInstance; liveMatches: LiveMatches } {
  const liveMatches = createLiveMatches(database, testLogger);
  return {
    app: buildApp({
      database,
      liveMatches,
      pingRedis: async () => Promise.resolve(),
      logger: testLogger,
      playGames,
      rateLimitRedis,
      decodeToken,
    }),
    liveMatches,
  };
}
