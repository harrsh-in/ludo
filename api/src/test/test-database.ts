import { PGlite } from '@electric-sql/pglite';
import { drizzle } from 'drizzle-orm/pglite';

import { databaseOptions } from '../db';

// A Postgres inside the test process. The caller closes the client.
export function createTestDatabase() {
  const client = new PGlite();
  return { client, database: drizzle({ client, ...databaseOptions }) };
}
