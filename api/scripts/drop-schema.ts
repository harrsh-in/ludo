import { Pool } from 'pg';

import { requireDatabaseUrl } from '../src/db/database-url';

if (process.env['NODE_ENV'] === 'production') {
  throw new Error(
    'The schema drop is disabled when NODE_ENV is production. Run it only against a local or throwaway database.',
  );
}

const databaseUrl = requireDatabaseUrl('drop the schema');
const databaseName = decodeURIComponent(new URL(databaseUrl).pathname.slice(1));
const confirmationFlagIndex = process.argv.indexOf('--confirm-drop');
const confirmedName =
  confirmationFlagIndex === -1
    ? undefined
    : process.argv[confirmationFlagIndex + 1];

if (confirmedName !== databaseName) {
  throw new Error(
    `Pass --confirm-drop ${databaseName} to drop the schema in database ${databaseName}. The name after the flag must match the database exactly.`,
  );
}

const pool = new Pool({ connectionString: databaseUrl });

try {
  await pool.query(
    'DROP SCHEMA public CASCADE; CREATE SCHEMA public; DROP SCHEMA IF EXISTS drizzle CASCADE;',
  );
  console.info(`Dropped and recreated the public schema in ${databaseName}.`);
} finally {
  await pool.end();
}
