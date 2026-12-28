import { defineConfig } from 'drizzle-kit';

import { requireDatabaseUrl } from './src/db/database-url';

export default defineConfig({
  out: './drizzle',
  schema: './src/db/schemas/index.ts',
  dialect: 'postgresql',
  casing: 'snake_case',
  verbose: true,
  strict: true,
  migrations: {
    prefix: 'timestamp',
  },
  dbCredentials: {
    url: requireDatabaseUrl('generate migrations'),
  },
});
