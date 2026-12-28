import type { FastifyBaseLogger } from 'fastify';

import { Redis } from 'ioredis';

export function createRedis(
  redisUrl: string,
  logger: FastifyBaseLogger,
): Redis {
  // One retry, so a request fails fast while Redis is down instead of waiting for it.
  const redis = new Redis(redisUrl, {
    lazyConnect: true,
    maxRetriesPerRequest: 1,
  });
  redis.on('error', (error) => {
    logger.error({ error }, 'Redis connection failed');
  });
  return redis;
}

export async function connectRedis(
  redis: Redis,
  retryWindowMs: number,
): Promise<void> {
  const { promise, resolve, reject } = Promise.withResolvers<unknown>();
  const timer = setTimeout(() => {
    reject(new Error(`Redis did not answer within ${retryWindowMs} ms.`));
  }, retryWindowMs);
  redis.once('ready', resolve);
  // Only the first try fails here. The client keeps trying, and its error listener logs each failure.
  redis.connect().catch(() => undefined);

  try {
    await promise;
  } finally {
    clearTimeout(timer);
  }
}
