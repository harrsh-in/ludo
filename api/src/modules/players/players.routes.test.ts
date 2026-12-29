import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import { sessions } from '../../db/schemas';
import { createTestApi } from '../../test/test-api';

let api: Awaited<ReturnType<typeof createTestApi>>;

beforeEach(async () => {
  api = await createTestApi();
});
afterEach(async () => {
  await api.close();
});

describe('a profile', () => {
  it('is made, read, renamed and deleted', async () => {
    const { player, token } = await api.signUp('  Kiara  ');
    expect(player).toEqual({
      hasPlayGames: false,
      id: player.id,
      name: 'Kiara',
    });

    const renamed = await api.call({
      method: 'PATCH',
      payload: { name: 'Navya' },
      token,
      url: '/players/me',
    });
    expect(renamed.json()).toEqual({ player: { ...player, name: 'Navya' } });

    const deleted = await api.call({
      method: 'DELETE',
      token,
      url: '/players/me',
    });
    expect(deleted.statusCode).toBe(204);
    const gone = await api.call({ token, url: '/players/me' });
    expect(gone.json()).toMatchObject({ code: 'SIGNED_OUT' });
  });

  it.each([
    // 14 letters of an Indian script are more than 14 characters to JavaScript.
    { name: 'क्षि'.repeat(14), statusCode: 201 },
    { name: 'a'.repeat(15), statusCode: 400 },
    { name: '   ', statusCode: 400 },
    { name: 'Kabir\nRohan', statusCode: 400 },
  ])('answers $statusCode for "$name"', async ({ name, statusCode }) => {
    const response = await api.call({
      method: 'POST',
      payload: { name },
      url: '/players',
    });

    expect(response.statusCode).toBe(statusCode);
  });
});

describe('a session', () => {
  it.each([
    { headers: {} },
    { headers: { authorization: 'Bearer unknown' } },
    { headers: { authorization: 'Basic unknown' } },
  ])('refuses $headers', async ({ headers }) => {
    const response = await api.call({ headers, url: '/players/me' });

    expect(response.statusCode).toBe(401);
    expect(response.json()).toMatchObject({ code: 'SIGNED_OUT' });
  });

  it('keeps a hash of the token, and notes its use once a day', async () => {
    const { token } = await api.signUp();
    const lastUse = async () => {
      const [saved] = await api.database.select().from(sessions);
      expect(saved?.tokenHash).not.toContain(token);
      return saved?.lastUsedAt.getTime() ?? 0;
    };
    const readProfile = async () => api.call({ token, url: '/players/me' });
    const atSignUp = await lastUse();

    await readProfile();
    expect(await lastUse()).toBe(atSignUp);

    await api.database.update(sessions).set({ lastUsedAt: new Date(0) });
    await readProfile();
    expect(await lastUse()).toBeGreaterThanOrEqual(atSignUp);
  });
});

it.each([undefined, '0', 'new'])(
  'asks app version %s to update',
  async (sent) => {
    const response = await api.app.inject({
      headers: sent === undefined ? {} : { 'x-ludo-protocol': sent },
      method: 'POST',
      payload: { name: 'Kabir' },
      url: '/players',
    });

    expect(response.statusCode).toBe(426);
    expect(response.json()).toMatchObject({ code: 'UPDATE_REQUIRED' });
  },
);

it.each([
  { method: 'POST', url: '/players' },
  { method: 'POST', url: '/sessions/play-games' },
  { method: 'DELETE', url: '/players/me' },
  { method: 'POST', url: '/matches' },
] as const)(
  'allows 10 of $method $url a minute from one address',
  async (request) => {
    const ask = async () => (await api.call(request)).statusCode;
    const answers = await Promise.all(Array.from({ length: 10 }, ask));

    expect(answers).not.toContain(429);
    expect(await ask()).toBe(429);
  },
);

it('allows 60 requests a minute from one address', async () => {
  const readProfile = async () => api.call({ url: '/players/me' });
  await Promise.all(Array.from({ length: 60 }, readProfile));

  expect((await readProfile()).json()).toMatchObject({
    code: 'TOO_MANY_REQUESTS',
  });
});
