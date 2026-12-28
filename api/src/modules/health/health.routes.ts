import type { Database } from '../../db';
import type { FastifyPluginAsync } from 'fastify';
import type { Redis } from 'ioredis';

import rateLimit from '@fastify/rate-limit';
import { sql } from 'drizzle-orm';

import { scopeLimit } from '../../lib/per-minute';

// An uptime service calls once a minute or so.
const maxRequestsPerMinute = 30;

export const okStatus = { status: 'ok' };

interface HealthDependencies {
  database: Database;
  pingRedis: () => Promise<unknown>;
  rateLimitRedis: Redis | undefined;
}

// Says whether Postgres and Redis answer. Public, so it has a limit for each address.
export const healthRoutes: FastifyPluginAsync<HealthDependencies> = async (
  fastify,
  { database, pingRedis, rateLimitRedis },
) => {
  await fastify.register(
    rateLimit,
    scopeLimit(maxRequestsPerMinute, 'health', rateLimitRedis),
  );

  fastify.get('/health', async () => {
    await Promise.all([database.execute(sql`select 1`), pingRedis()]);
    return okStatus;
  });
};
