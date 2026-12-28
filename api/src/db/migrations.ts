import type { Pool } from 'pg';

import { resolve } from 'node:path';

import { readMigrationFiles } from 'drizzle-orm/migrator';
import { drizzle } from 'drizzle-orm/node-postgres';
import { migrate } from 'drizzle-orm/node-postgres/migrator';
import { Client } from 'pg';

// Relative to the working directory, which must be the api folder. The folder is the same for `src` and `dist`.
export const migrationsFolder = resolve(process.cwd(), 'drizzle');

// Serialises concurrent runs, such as two replicas or a retried deploy.
const migrationLockKey = 7_305_201;

// DDL waiting on a table lock blocks every later query on that table, so a migration fails after this wait.
const migrationLockTimeout = '10s';

export async function runMigrations(databaseUrl: string): Promise<void> {
  const client = new Client({ connectionString: databaseUrl });
  await client.connect();

  try {
    await client.query('SELECT pg_advisory_lock($1)', [migrationLockKey]);
    // Set after the advisory lock, because lock_timeout also limits the wait for that lock.
    await client.query(`SET lock_timeout = '${migrationLockTimeout}'`);
    await migrate(drizzle({ client }), { migrationsFolder });
  } finally {
    await client.end();
  }
}

// Drizzle stamps each applied migration with the `when` of its journal entry.
export async function isSchemaCurrent(pool: Pool): Promise<boolean> {
  const bundledMigrations = readMigrationFiles({ migrationsFolder });
  const latestBundled = bundledMigrations.at(-1)?.folderMillis;

  if (latestBundled === undefined) {
    return true;
  }

  const tableLookup = await pool.query<{ isPresent: boolean }>(
    `SELECT to_regclass('drizzle.__drizzle_migrations') IS NOT NULL AS "isPresent"`,
  );

  if (tableLookup.rows[0]?.isPresent !== true) {
    return false;
  }

  const latestApplied = await pool.query<{ appliedAt: string | null }>(
    'SELECT max(created_at) AS "appliedAt" FROM drizzle.__drizzle_migrations',
  );
  const appliedAt = latestApplied.rows[0]?.appliedAt;

  if (appliedAt === null || appliedAt === undefined) {
    return false;
  }

  return Number(appliedAt) >= latestBundled;
}
