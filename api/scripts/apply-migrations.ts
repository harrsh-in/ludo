import { requireDatabaseUrl } from '../src/db/database-url';
import { runMigrations } from '../src/db/migrations';

const databaseUrl = requireDatabaseUrl('apply migrations');

try {
  await runMigrations(databaseUrl);
  console.info('Migrations applied successfully.');
} catch (error) {
  console.error(
    'Migrations failed. Read the error below, fix the cause, then run the migrations again.',
    error,
  );
  process.exitCode = 1;
}
