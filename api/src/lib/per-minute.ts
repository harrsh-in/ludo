import type { RateLimitPluginOptions } from '@fastify/rate-limit';
import type { RouteShorthandOptions } from 'fastify';
import type { Redis } from 'ioredis';

import { AppError } from './errors';

export const tooManyRequests = () =>
  new AppError('TOO_MANY_REQUESTS', 'Too many tries, wait a minute', 429);

// A rate limit of [max] requests a minute, for @fastify/rate-limit.
export const perMinute = (max: number) => ({
  max,
  timeWindow: '1 minute',
  errorResponseBuilder: tooManyRequests,
});

// The limit of all routes of a [scope]. In Redis, when given, its counts outlive a restart or deploy, and are apart from those of other scopes. While Redis is down, requests pass.
export const scopeLimit = (
  max: number,
  scope: string,
  redis: Redis | undefined,
): RateLimitPluginOptions => ({
  ...perMinute(max),
  ...(redis && { redis, nameSpace: `ludo-limit-${scope}-`, skipOnError: true }),
});

// The route option of what a stranger could try over and over (docs/ONLINE.md).
export const strictLimit: Pick<RouteShorthandOptions, 'config'> = {
  config: { rateLimit: perMinute(10) },
};
