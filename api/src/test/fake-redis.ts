import type { Redis } from 'ioredis';

import { z } from 'zod';

type Done = (error: Error | null, counted: [number, number]) => void;

// Redis as the rate limiter asks it: one script that counts a key, here in memory.
export function fakeRedis() {
  const counts = new Map<string, number>();
  const state = { isDown: false };
  const redis = z.custom<Redis>().parse({
    defineCommand: () => undefined,
    rateLimit: (key: string, ...rest: unknown[]) => {
      const count = (counts.get(key) ?? 0) + 1;
      counts.set(key, count);
      z.custom<Done>().parse(rest.at(-1))(
        state.isDown ? new Error('Redis is down') : null,
        [count, 60_000],
      );
    },
  });
  return { counts, redis, state };
}
