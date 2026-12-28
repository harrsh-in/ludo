import { describe, expect, it } from 'vitest';

import { buildTestApp } from './test/build-test-app';
import { fakeRedis } from './test/fake-redis';

describe('buildApp', () => {
  it('answers the liveness probe', async () => {
    const { app } = buildTestApp();
    const response = await app.inject({ method: 'GET', url: '/live' });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({ status: 'ok' });
    await app.close();
  });
});

describe('the rate limits', () => {
  const { counts, redis, state } = fakeRedis();
  // Asked with no token, so the answer is 401 until a limit is reached.
  const askTimes = async (times: number) => {
    const { app } = buildTestApp({ rateLimitRedis: redis });
    const answers = await Promise.all(
      Array.from({ length: times }, async () =>
        app.inject({
          headers: { 'x-ludo-protocol': '1' },
          url: '/players/me',
        }),
      ),
    );
    await app.inject('/health');
    await app.close();
    return answers.map(({ statusCode }) => statusCode);
  };

  it('are counted in Redis, so a restart keeps them', async () => {
    await askTimes(60);

    expect(await askTimes(1)).toEqual([429]);
    // The game and the health check count apart.
    expect([...counts.keys()]).toEqual([
      'ludo-limit-game-127.0.0.1',
      'ludo-limit-health-127.0.0.1',
    ]);
  });

  it('let requests pass while Redis is down', async () => {
    state.isDown = true;

    expect(await askTimes(1)).toEqual([401]);
  });
});
