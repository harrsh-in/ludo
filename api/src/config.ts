import { z } from 'zod';

const envSchema = z.object({
  NODE_ENV: z
    .enum(['development', 'test', 'production'])
    .default('development'),
  HOST: z.string().default('127.0.0.1'),
  PORT: z.coerce.number().int().positive().default(8000),
  LOG_LEVEL: z
    .enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace'])
    .default('info'),
  DATABASE_URL: z.url(),
  DATABASE_POOL_MAX: z.coerce.number().int().positive().default(10),
  DATABASE_STATEMENT_TIMEOUT_MS: z.coerce
    .number()
    .int()
    .positive()
    .default(30_000),
  REDIS_URL: z.url(),
  // The OAuth client of the game server for Play Games sign in (docs/ONLINE.md). Without both, people play as guests only.
  PLAY_GAMES_CLIENT_ID: z.string().min(1).optional(),
  PLAY_GAMES_CLIENT_SECRET: z.string().min(1).optional(),
  // How long the API waits for Redis at the start, such as after a reboot of the server.
  REDIS_STARTUP_RETRY_WINDOW_MS: z.coerce
    .number()
    .int()
    .positive()
    .default(30_000),
});

export type ApiEnv = z.infer<typeof envSchema>;

export function parseEnv(source: NodeJS.ProcessEnv): ApiEnv {
  return envSchema.parse(source);
}
