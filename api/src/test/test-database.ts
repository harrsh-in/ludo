import { PGlite } from '@electric-sql/pglite';
import { drizzle } from 'drizzle-orm/pglite';
import { migrate } from 'drizzle-orm/pglite/migrator';

import { databaseOptions } from '../db';
import { migrationsFolder } from '../db/migrations';

// A Postgres inside the test process, with the tables of the app. The caller closes the client.
export async function createTestDatabase() {
  const client = new PGlite();
  const database = drizzle({ client, ...databaseOptions });
  await migrate(database, { migrationsFolder });
  return { client, database };
}
