import type { Guest } from '../../test/test-api';

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { createTestApi } from '../../test/test-api';

const client = { clientId: 'game-server', clientSecret: 'hush' };
const url = '/sessions/play-games';

let api: Awaited<ReturnType<typeof createTestApi>>;

// Google as the server asks it: the code "code-x" is of the player "x".
const google = vi.fn(
  async (
    _address: string,
    sent: { body?: URLSearchParams; headers?: { authorization: string } },
  ) => {
    if (!sent.body) {
      const [, playerId] = sent.headers?.authorization.split(' ') ?? [];
      return Promise.resolve(Response.json({ playerId }));
    }
    const [kind, player] = sent.body.get('code')?.split('-') ?? [];
    return Promise.resolve(
      Response.json(
        kind === 'code'
          ? { access_token: player }
          : { error: kind === 'used' ? 'invalid_grant' : 'invalid_client' },
      ),
    );
  },
);

beforeEach(async () => {
  vi.stubGlobal('fetch', google);
  api = await createTestApi(client);
});
afterEach(async () => {
  await api.close();
  vi.unstubAllGlobals();
});

const signIn = async (authCode: string, token?: string) =>
  api.call({
    method: 'POST',
    payload: { authCode, name: 'Kiara' },
    url,
    ...(token !== undefined && { token }),
  });

const signedIn = async (authCode: string, token?: string) =>
  (await signIn(authCode, token)).json<Pick<Guest, 'player' | 'token'>>();

const readProfile = async (token: string) =>
  (await api.call({ token, url: '/players/me' })).json<unknown>();

describe('a sign in with Play Games', () => {
  it('makes a profile once, and finds it again on a new phone', async () => {
    const first = await signedIn('code-a');
    expect(first.player).toMatchObject({ hasPlayGames: true, name: 'Kiara' });
    expect(await readProfile(first.token)).toEqual({ player: first.player });
    const [address, sent] = google.mock.calls[0] ?? [];
    expect(address).toBe('https://oauth2.googleapis.com/token');
    expect(Object.fromEntries(sent?.body ?? [])).toEqual({
      client_id: client.clientId,
      client_secret: client.clientSecret,
      code: 'code-a',
      grant_type: 'authorization_code',
      redirect_uri: '',
    });

    expect((await signedIn('code-a')).player).toEqual(first.player);
  });

  it('gives a guest its Play Games player', async () => {
    const guest = await api.signUp('Kabir');
    const { player } = await signedIn('code-a', guest.token);

    expect(player).toEqual({ ...guest.player, hasPlayGames: true });
  });

  it('moves a guest phone to the known profile', async () => {
    const known = await signedIn('code-a');
    const guest = await api.signUp();

    const { player } = await signedIn('code-a', guest.token);

    expect(player).toEqual(known.player);
    expect(await readProfile(guest.token)).toMatchObject({
      code: 'SIGNED_OUT',
    });
  });

  it('keeps a guest who is in a game', async () => {
    await signedIn('code-a');
    const guest = await api.signUp();
    await api.call({ method: 'POST', token: guest.token, url: '/matches' });

    const refused = await signIn('code-a', guest.token);

    expect(refused.statusCode).toBe(409);
    expect(refused.json()).toMatchObject({ code: 'IN_A_MATCH' });
    expect(await readProfile(guest.token)).toEqual({ player: guest.player });
  });

  it('leaves the profile of another Play Games player alone', async () => {
    const first = await signedIn('code-a');

    const second = await signedIn('code-b', first.token);

    expect(second.player.id).not.toBe(first.player.id);
    expect(await readProfile(first.token)).toEqual({ player: first.player });
  });

  it.each([
    { authCode: 'used-a', statusCode: 401, code: 'PLAY_GAMES_REFUSED' },
    // Such as a wrong secret of the server.
    { authCode: 'broken-a', statusCode: 500, code: 'INTERNAL_ERROR' },
    { authCode: '', statusCode: 400, code: 'VALIDATION_ERROR' },
  ])('answers $code', async ({ authCode, statusCode, code }) => {
    const response = await signIn(authCode);

    expect(response.statusCode).toBe(statusCode);
    expect(response.json()).toMatchObject({ code });
  });

  it('refuses a token nobody has', async () => {
    const response = await signIn('code-a', 'unknown');

    expect(response.json()).toMatchObject({ code: 'SIGNED_OUT' });
  });

  it('is refused while the server has no client of Play Games', async () => {
    const unset = await createTestApi();

    const response = await unset.call({
      method: 'POST',
      payload: { authCode: 'code-a', name: 'Kiara' },
      url,
    });

    expect(response.json()).toMatchObject({ code: 'PLAY_GAMES_REFUSED' });
    await unset.close();
  });
});
