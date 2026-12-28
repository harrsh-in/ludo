import { requireDatabaseUrl } from '../src/db/database-url';
import { runMigrations } from '../src/db/migrations';
import { serializeError } from '../src/lib/logger';

const databaseUrl = requireDatabaseUrl('apply migrations');

try {
  await runMigrations(databaseUrl);
  console.info('Migrations applied successfully.');
} catch (error) {
  console.error(
    'Migrations failed. Read the error below, fix the cause, then run the migrations again.',
    // Without the values that the database names.
    error instanceof Error ? serializeError(error) : error,
  );
  process.exitCode = 1;
}
