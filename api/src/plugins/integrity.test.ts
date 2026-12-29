import type { DecodeToken } from '../modules/integrity/google-decoder';
import type { InjectOptions } from 'fastify';

import { createHash } from 'node:crypto';

import { afterEach, describe, expect, it, vi } from 'vitest';

import { buildTestApp } from '../test/build-test-app';
import { fakeRedis } from '../test/fake-redis';
import { testLogger } from '../test/test-logger';
import { goodVerdict } from '../test/verdict';

// The same example as in mobile/test/play_integrity_test.dart: both sides must make one hash.
// POST\n/players\n{"name":"कबीर"}
const signUpHash =
  '0de665e066c14efee5079e3d70ed3cb3b22e3f3e71125f6fc506125021bfe29d';

const hashOf = (content: string) =>
  createHash('sha256').update(content).digest('hex');

const protectedRequests = [
  { method: 'POST', url: '/players' },
  { method: 'POST', url: '/sessions/play-games' },
  { method: 'DELETE', url: '/players/me' },
  { method: 'POST', url: '/matches' },
  { method: 'POST', url: '/matches/join' },
] as const;

// An app that asks for proofs, with a database that has no connection: a request that reached it would fail with 500.
async function send(
  decodeToken: DecodeToken,
  { headers, ...options }: InjectOptions,
  times = 1,
) {
  const { app } = buildTestApp({ decodeToken });
  const answers = await Promise.all(
    [...Array.from({ length: times }).keys()].map(async (count) =>
      app.inject({
        ...options,
        headers: {
          'x-ludo-protocol': '1',
          ...(options.payload !== undefined && {
            'content-type': 'application/json',
          }),
          // A new one each time, as a token works once.
          'x-integrity-token': `token ${count}`,
          ...headers,
        },
      }),
    ),
  );
  await app.close();
  return answers.find(({ statusCode }) => statusCode === 429) ?? answers[0];
}

const reading =
  (requestHash: string): DecodeToken =>
  async () =>
    Promise.resolve(goodVerdict(requestHash));
const unknownToken: DecodeToken = async () => Promise.resolve(null);

afterEach(() => vi.restoreAllMocks());

describe('the proof of Google Play', () => {
  it.each(protectedRequests)(
    'is needed for $method $url, with a token that is missing or wrong',
    async ({ method, url }) => {
      const logged = vi.spyOn(testLogger, 'warn');
      const responses = await Promise.all(
        ['', 'fake'].map(async (token) =>
          send(unknownToken, {
            method,
            url,
            ...(method === 'POST' && { payload: '{}' }),
            headers: { 'x-integrity-token': token },
          }),
        ),
      );

      for (const response of responses) {
        expect(response?.statusCode).toBe(403);
        expect(response?.json()).toMatchObject({ code: 'INTEGRITY_FAILED' });
      }
      expect(logged).toHaveBeenCalledTimes(2);
    },
  );

  it('lets the request of the real app pass, hashed as the app does', async () => {
    const response = await send(reading(signUpHash), {
      method: 'POST',
      url: '/players',
      payload: '{"name":"कबीर"}',
    });
    // Past the check, to the database that is not there.
    expect(response?.json()).toMatchObject({ code: 'INTERNAL_ERROR' });
  });

  it('is checked before the session, on a delete too', async () => {
    const response = await send(reading(hashOf('DELETE\n/players/me\n')), {
      method: 'DELETE',
      url: '/players/me',
    });
    expect(response?.json()).toMatchObject({ code: 'SIGNED_OUT' });
  });

  const good = goodVerdict(signUpHash);
  const { deviceIntegrity, environmentDetails } = good;

  it.each([
    [
      403,
      'PHONE_ONLY',
      {
        deviceIntegrity: {
          deviceRecognitionVerdict: ['MEETS_VIRTUAL_INTEGRITY'],
        },
      },
    ],
    [
      403,
      'PLAY_PROTECT',
      {
        environmentDetails: {
          ...environmentDetails,
          playProtectVerdict: 'HIGH_RISK',
        },
      },
    ],
    [
      403,
      'RISKY_APP',
      {
        environmentDetails: {
          ...environmentDetails,
          appAccessRiskVerdict: { appsDetected: ['UNKNOWN_CONTROLLING'] },
        },
      },
    ],
    [
      403,
      'OVERLAY_APP',
      {
        environmentDetails: {
          ...environmentDetails,
          appAccessRiskVerdict: { appsDetected: ['UNKNOWN_OVERLAYS'] },
        },
      },
    ],
    [
      429,
      'TOO_MANY_CHECKS',
      {
        deviceIntegrity: {
          ...deviceIntegrity,
          recentDeviceActivity: { deviceActivityLevel: 'LEVEL_4' },
        },
      },
    ],
    [503, 'INTEGRITY_UNAVAILABLE', { environmentDetails: {} }],
    [
      426,
      'UPDATE_REQUIRED',
      { appIntegrity: { ...good.appIntegrity, versionCode: '4' } },
    ],
  ])(
    'answers %i %s for a verdict against the phone',
    async (status, code, changes) => {
      const response = await send(
        async () => Promise.resolve({ ...good, ...changes }),
        { method: 'POST', url: '/players', payload: '{"name":"कबीर"}' },
      );

      expect(response?.statusCode).toBe(status);
      expect(response?.json()).toMatchObject({ code });
    },
  );

  it('answers 503 and lets nobody pass while Google cannot be asked', async () => {
    const logged = vi.spyOn(testLogger, 'error');
    const response = await send(
      async () => Promise.reject(new Error('quota')),
      { method: 'POST', url: '/players', payload: '{}' },
    );

    expect(response?.statusCode).toBe(503);
    expect(response?.json()).toMatchObject({ code: 'INTEGRITY_UNAVAILABLE' });
    expect(logged).toHaveBeenCalledWith(
      { route: '/players', ip: '127.0.0.1', reason: 'Error: quota' },
      'Integrity check could not run',
    );
  });

  it.each([
    // Past the check, to the database that is not there.
    ['DELETE\n/players/me\n\nBearer secret', 'INTERNAL_ERROR'],
    // Made for another login, or for none.
    ['DELETE\n/players/me\n', 'INTEGRITY_FAILED'],
  ])('takes a proof of a login only if made for it: %j', async (made, code) => {
    const response = await send(reading(hashOf(made)), {
      method: 'DELETE',
      url: '/players/me',
      headers: { authorization: 'Bearer secret' },
    });

    expect(response?.json()).toMatchObject({ code });
  });

  it('takes each token once, and asks Google 200 times a day for an address', async () => {
    const decodeToken = vi.fn<DecodeToken>(unknownToken);
    const { app } = buildTestApp({ decodeToken });
    // Another route each time would pass the rate limit of a minute, so the clock moves on instead.
    vi.useFakeTimers({ toFake: ['Date'] });
    const ask = async (token: string) => {
      vi.advanceTimersByTime(61_000);
      const response = await app.inject({
        method: 'POST',
        url: '/players',
        payload: '{}',
        headers: {
          'x-ludo-protocol': '1',
          'content-type': 'application/json',
          'x-integrity-token': token,
        },
      });
      return response.json<{ code: string }>().code;
    };

    expect(await ask('first')).toBe('INTEGRITY_FAILED');
    await ask('first');
    expect(decodeToken).toHaveBeenCalledTimes(1);
    // One after another, as each moves the clock.
    const askTimes = async (count: number): Promise<void> => {
      if (count > 0) {
        await ask(`token ${count}`);
        await askTimes(count - 1);
      }
    };
    await askTimes(199);

    expect(await ask('one more')).toBe('TOO_MANY_CHECKS');
    expect(decodeToken).toHaveBeenCalledTimes(200);
    vi.useRealTimers();
    await app.close();
  });

  // The rate limits pass while Redis is down, but a proof could then be used again.
  it('lets nobody pass while Redis is down', async () => {
    const { redis, state } = fakeRedis();
    state.isDown = true;
    const decodeToken = vi.fn<DecodeToken>(reading(signUpHash));
    const { app } = buildTestApp({ decodeToken, rateLimitRedis: redis });
    const response = await app.inject({
      method: 'POST',
      url: '/players',
      payload: '{}',
      headers: {
        'x-ludo-protocol': '1',
        'content-type': 'application/json',
        'x-integrity-token': 'token',
      },
    });

    expect(response.json()).toMatchObject({ code: 'INTEGRITY_UNAVAILABLE' });
    expect(decodeToken).not.toHaveBeenCalled();
    await app.close();
  });

  it.each([
    ['POST', '/players/'],
    ['POST', '/Players'],
    ['POST', '//players'],
    ['POST', '/sessions/play-games/'],
    ['DELETE', '/players/me/'],
    ['POST', '/matches/'],
    ['POST', '/matches/join/'],
  ] as const)('has no second address: %s %s', async (method, url) => {
    const response = await send(unknownToken, { method, url, payload: '{}' });
    expect(response?.statusCode).toBe(404);
  });

  it('guards a route asked for with encoded letters too', async () => {
    const response = await send(unknownToken, {
      method: 'POST',
      url: '/pl%61yers',
      payload: '{}',
    });
    expect(response?.statusCode).toBe(403);
  });

  it('comes after the rate limit, so junk does not reach Google', async () => {
    const decodeToken = vi.fn<DecodeToken>(unknownToken);
    const response = await send(
      decodeToken,
      { method: 'POST', url: '/players', payload: '{}' },
      11,
    );

    expect(response?.statusCode).toBe(429);
    expect(decodeToken).toHaveBeenCalledTimes(10);
  });
});
