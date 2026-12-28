import type { RouteShorthandOptions } from 'fastify';

import { AppError } from './errors';

// A rate limit of [max] requests a minute, for @fastify/rate-limit.
export const perMinute = (max: number) => ({
  max,
  timeWindow: '1 minute',
  errorResponseBuilder: () =>
    new AppError('TOO_MANY_REQUESTS', 'Too many tries, wait a minute', 429),
});

// The route option of what a stranger could try over and over (docs/ONLINE.md).
export const strictLimit: Pick<RouteShorthandOptions, 'config'> = {
  config: { rateLimit: perMinute(10) },
};
