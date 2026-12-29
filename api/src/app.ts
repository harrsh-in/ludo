import type { Database } from './db';
import type { DecodeToken } from './modules/integrity/google-decoder';
import type { LiveMatches } from './modules/matches/live-matches';
import type { PlayGamesClient } from './modules/sessions/play-games';
import type { FastifyBaseLogger, FastifyInstance } from 'fastify';
import type { Redis } from 'ioredis';

import { randomUUID } from 'node:crypto';

import rateLimit from '@fastify/rate-limit';
import websocket from '@fastify/websocket';
import Fastify from 'fastify';

import { AppError, handleError } from './lib/errors';
import { scopeLimit } from './lib/per-minute';
import { healthRoutes, okStatus } from './modules/health/health.routes';
import { matchSocketRoutes } from './modules/matches/match.socket';
import { matchesRoutes } from './modules/matches/matches.routes';
import { playersRoutes, signUpRoutes } from './modules/players/players.routes';
import { playGamesRoutes } from './modules/sessions/sessions.routes';
import { addProofGuard } from './plugins/integrity';
import { requireProtocol } from './plugins/protocol';
import { addSessionGuard } from './plugins/session';

// For each address, over all routes that set no limit of their own (docs/ONLINE.md).
const maxRequestsPerMinute = 60;
// No message of the game is near this big.
const maxMessageBytes = 1024;

interface AppDependencies {
  database: Database;
  liveMatches: LiveMatches;
  pingRedis: () => Promise<unknown>;
  logger: FastifyBaseLogger;
  // Where the rate limits are counted. Unset in tests, which count in memory.
  rateLimitRedis?: Redis | undefined;
  // Unset until the Play Games client is set up, and then people play as guests only.
  playGames?: PlayGamesClient | undefined;
  // Unset outside production, where no proof of Google Play is asked for.
  decodeToken?: DecodeToken | undefined;
}

export function buildApp({
  database,
  liveMatches,
  pingRedis,
  logger,
  playGames,
  rateLimitRedis,
  decodeToken,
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
  app.setNotFoundHandler(() => {
    throw new AppError('NOT_FOUND', 'This address does not exist', 404);
  });
  app.register(websocket, {
    options: { maxPayload: maxMessageBytes },
    // The phones hear that the server restarts, and connect again.
    preClose: async () => liveMatches.stop(),
  });
  app.get('/live', () => okStatus);
  app.register(healthRoutes, { database, pingRedis, rateLimitRedis });

  // What the game asks. `/live` and `/health` stay outside, as monitors send no header.
  app.register(async (online) => {
    await online.register(
      rateLimit,
      scopeLimit(maxRequestsPerMinute, 'game', rateLimitRedis),
    );
    online.addHook('onRequest', requireProtocol);
    addProofGuard(online, decodeToken);
    online.register(signUpRoutes, { database });
    online.register(playGamesRoutes, { database, liveMatches, playGames });
    online.register((signedIn, _options, done) => {
      addSessionGuard(signedIn, database);
      signedIn.register(playersRoutes, {
        database,
        liveMatches,
        prefix: '/players',
      });
      signedIn.register(matchSocketRoutes, {
        liveMatches,
        prefix: '/matches',
      });
      signedIn.register(matchesRoutes, {
        database,
        liveMatches,
        prefix: '/matches',
      });
      done();
    });
  });

  return app;
}
