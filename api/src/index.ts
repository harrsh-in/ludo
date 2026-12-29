import { buildApp } from './app';
import { parseEnv } from './config';
import { createDatabase, isSchemaCurrent } from './db';
import { createLogger } from './lib/logger';
import { connectRedis, createRedis } from './lib/redis';
import { createGoogleDecoder } from './modules/integrity/google-decoder';
import { scheduleCleanup } from './modules/matches/cleanup';
import { createLiveMatches } from './modules/matches/live-matches';

const shutdownTimeoutMs = 10_000;

const env = parseEnv(process.env);
const logger = createLogger(env);
const { database, pool } = createDatabase(env, logger);
const redis = createRedis(env.REDIS_URL, logger);
const liveMatches = createLiveMatches(database, logger);
const {
  PLAY_GAMES_CLIENT_ID: clientId,
  PLAY_GAMES_CLIENT_SECRET: clientSecret,
  PLAY_INTEGRITY_SERVICE_ACCOUNT: serviceAccount,
} = env;
const app = buildApp({
  database,
  liveMatches,
  pingRedis: async () => redis.ping(),
  logger,
  rateLimitRedis: redis,
  decodeToken:
    env.NODE_ENV === 'production' && serviceAccount
      ? createGoogleDecoder(serviceAccount)
      : undefined,
  playGames:
    clientId !== undefined && clientSecret !== undefined
      ? { clientId, clientSecret }
      : undefined,
});

app.addHook('onReady', async () => {
  await connectRedis(redis, env.REDIS_STARTUP_RETRY_WINDOW_MS);
  if (!(await isSchemaCurrent(pool))) {
    throw new Error(
      'The database has pending migrations. Apply them, then start the API again.',
    );
  }
});
scheduleCleanup(app, database, liveMatches);
app.addHook('onClose', async () => {
  redis.disconnect();
  await pool.end();
});

async function shutDown(): Promise<void> {
  // A stuck connection must not keep the process alive.
  setTimeout(() => process.exit(1), shutdownTimeoutMs).unref();
  await app.close();
}

process.once('SIGINT', () => void shutDown());
process.once('SIGTERM', () => void shutDown());

try {
  await app.listen({ port: env.PORT, host: env.HOST });
} catch (error) {
  logger.fatal({ error }, 'The API did not start');
  process.exitCode = 1;
  await shutDown();
}
