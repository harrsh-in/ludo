import type { Database } from './db';
import type { FastifyBaseLogger, FastifyInstance } from 'fastify';

import { randomUUID } from 'node:crypto';

import Fastify from 'fastify';

import { handleError } from './lib/errors';
import { healthRoutes, okStatus } from './modules/health/health.routes';

interface AppDependencies {
  database: Database;
  pingRedis: () => Promise<unknown>;
  logger: FastifyBaseLogger;
}

export function buildApp({
  database,
  pingRedis,
  logger,
}: AppDependencies): FastifyInstance {
  const app = Fastify({
    loggerInstance: logger,
    genReqId: () => randomUUID(),
    // The proxy (nginx/ludo.conf) reaches the API from a private address of Docker. It passes on the address of the client, which counts for the rate limits.
    trustProxy: 'uniquelocal',
    requestTimeout: 30_000,
    // The wait for Redis at the start has its own limit, REDIS_STARTUP_RETRY_WINDOW_MS.
    pluginTimeout: 0,
    forceCloseConnections: 'idle',
  });

  app.setErrorHandler(handleError);
  app.get('/live', () => okStatus);
  app.register(healthRoutes, { database, pingRedis });

  return app;
}
