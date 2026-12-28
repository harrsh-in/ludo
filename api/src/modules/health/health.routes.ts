import type { Database } from '../../db';
import type { FastifyPluginAsync } from 'fastify';

import rateLimit from '@fastify/rate-limit';
import { sql } from 'drizzle-orm';

import { perMinute } from '../../lib/per-minute';

// An uptime service calls once a minute or so.
const maxRequestsPerMinute = 30;

export const okStatus = { status: 'ok' };

interface HealthDependencies {
  database: Database;
  pingRedis: () => Promise<unknown>;
}

// Says whether Postgres and Redis answer. Public, so it has a limit for each address.
export const healthRoutes: FastifyPluginAsync<HealthDependencies> = async (
  fastify,
  { database, pingRedis },
) => {
  await fastify.register(rateLimit, perMinute(maxRequestsPerMinute));

  fastify.get('/health', async () => {
    await Promise.all([database.execute(sql`select 1`), pingRedis()]);
    return okStatus;
  });
};
