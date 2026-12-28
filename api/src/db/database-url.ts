export function requireDatabaseUrl(purpose: string): string {
  const databaseUrl = process.env['DATABASE_URL'];

  if (databaseUrl === undefined || databaseUrl === '') {
    throw new Error(
      `DATABASE_URL is not set. Set it in the environment, or run the command through Infisical, then try to ${purpose} again.`,
    );
  }

  return databaseUrl;
}
