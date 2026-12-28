import type { ApiEnv } from '../config';
import type { PgDatabase, PgQueryResultHKT } from 'drizzle-orm/pg-core';
import type { FastifyBaseLogger } from 'fastify';

import { drizzle } from 'drizzle-orm/node-postgres';
import { Pool } from 'pg';

import * as schemas from './schemas';

export { isSchemaCurrent } from './migrations';

// Any Postgres driver, as the tests use another one.
export type Database = PgDatabase<PgQueryResultHKT, typeof schemas>;

export const databaseOptions = {
  schema: schemas,
  casing: 'snake_case',
} as const;

interface DatabaseClient {
  database: Database;
  pool: Pool;
}

export function createDatabase(
  env: Pick<
    ApiEnv,
    'DATABASE_POOL_MAX' | 'DATABASE_STATEMENT_TIMEOUT_MS' | 'DATABASE_URL'
  >,
  logger: FastifyBaseLogger,
): DatabaseClient {
  const pool = new Pool({
    connectionString: env.DATABASE_URL,
    max: env.DATABASE_POOL_MAX,
    connectionTimeoutMillis: 5_000,
    // UTC keeps session-local date functions stable; the timeouts stop one slow query from holding locks and a connection.
    options: `-c timezone=UTC -c statement_timeout=${env.DATABASE_STATEMENT_TIMEOUT_MS}`,
  });
  // Without a listener, a dropped idle connection stops the process.
  pool.on('error', (error) => {
    logger.error({ error }, 'Database connection failed');
  });
  const database = drizzle({
    client: pool,
    ...databaseOptions,
    logger: {
      // The parameters hold emails, tokens and password hashes, so they are never logged.
      logQuery: (query) => {
        logger.debug({ query }, 'Database query');
      },
    },
  });
  return { database, pool };
}
