// A rate limit of [max] requests a minute, for @fastify/rate-limit.
export const perMinute = (max: number) => ({ max, timeWindow: '1 minute' });
