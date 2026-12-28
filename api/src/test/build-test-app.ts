import type { Database } from '../db';
import type { FastifyInstance } from 'fastify';

import { drizzle } from 'drizzle-orm/pglite';

import { buildApp } from '../app';
import { testLogger } from './test-logger';

// The default database has no connection, so only a test that reaches it has to make one.
export function buildTestApp(database: Database = drizzle.mock()): {
  app: FastifyInstance;
} {
  return {
    app: buildApp({
      database,
      pingRedis: async () => Promise.resolve(),
      logger: testLogger,
    }),
  };
}
