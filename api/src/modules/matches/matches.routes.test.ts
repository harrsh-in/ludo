import type { Guest } from '../../test/test-api';
import type { LiveState } from './live-match';

import { eq } from 'drizzle-orm';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { matches } from '../../db/schemas';
import { createTestApi } from '../../test/test-api';
import { testLink } from '../../test/test-link';
import { testLogger } from '../../test/test-logger';
import { createLiveMatches } from './live-matches';
import { closeCodes } from './match-messages';
import { createMatch } from './matches.service';

let api: Awaited<ReturnType<typeof createTestApi>>;
let host: Guest;
let guest: Guest;

beforeEach(async () => {
  api = await createTestApi();
  host = await api.signUp('Kabir');
  guest = await api.signUp('Rohan');
});
afterEach(async () => {
  vi.useRealTimers();
  await api.close();
});

const create = async ({ remoteAddress, token }: Guest) =>
  api.call({ method: 'POST', remoteAddress, token, url: '/matches' });

const join = async ({ remoteAddress, token }: Guest, code: string) =>
  api.call({
    method: 'POST',
    payload: { code },
    remoteAddress,
    token,
    url: '/matches/join',
  });

const currentOf = async ({ token }: Guest) => {
  const response = await api.call({ token, url: '/matches/current' });
  return response.json<{ matchId: string | null }>().matchId;
};

async function liveMatch(matchId: string) {
  const match = await api.liveMatches.find(matchId);
  if (!match) {
    throw new Error('no such match');
  }
  return match;
}

// The lobby that [host] makes, with [joiners] in it.
async function lobby(...joiners: Guest[]) {
  const response = await create(host);
  const match = await liveMatch(response.json<{ matchId: string }>().matchId);
  const code = match.state.code ?? '';
  // One after another, so they are in this order.
  await joiners.reduce(async (earlier, joiner) => {
    await earlier;
    await join(joiner, code);
  }, Promise.resolve());
  return { code, match };
}

const names = ({ people }: LiveState) => people.map((person) => person.name);

describe('a lobby', () => {
  it('is made with a 6 digit code, and others join it', async () => {
    const response = await create(host);
    expect(response.statusCode).toBe(201);

    const { matchId } = response.json<{ matchId: string }>();
    const { code } = (await liveMatch(matchId)).state;
    expect(code).toMatch(/^\d{6}$/);

    const joined = await join(guest, code ?? '');
    expect(joined.json()).toEqual({ matchId });
    expect(await currentOf(guest)).toBe(matchId);
    expect((await liveMatch(matchId)).state).toMatchObject({
      hostId: host.player.id,
      status: 'lobby',
      version: 1,
    });
  });

  it('takes a second join of the same person as done', async () => {
    const { code, match } = await lobby(guest);

    expect((await join(guest, code)).statusCode).toBe(200);
    expect(names(match.state)).toEqual(['Kabir', 'Rohan']);
  });

  it('has no 5th seat', async () => {
    const { code } = await lobby(guest, await api.signUp(), await api.signUp());
    const response = await join(await api.signUp(), code);

    expect(response.statusCode).toBe(409);
    expect(response.json()).toMatchObject({ code: 'MATCH_FULL' });
  });

  it('gives the last seat to one of two who ask at once', async () => {
    const { code, match } = await lobby(guest, await api.signUp());
    const late = [await api.signUp('Kiara'), await api.signUp('Navya')];
    const answers = await Promise.all(
      late.map(async (person) => join(person, code)),
    );

    expect(answers.map(({ statusCode }) => statusCode)).toEqual(
      expect.arrayContaining([200, 409]),
    );
    expect(match.state.people).toHaveLength(4);
  });

  it('lets each person have one open game', async () => {
    const { code } = await lobby(guest);
    const other = await api.signUp();
    await create(other);

    for (const response of [await create(guest), await join(other, code)]) {
      expect(response.json()).toMatchObject({ code: 'IN_A_MATCH' });
    }
  });

  it('gives no second game to two requests at once', async () => {
    const answers = await Promise.all([create(host), create(host)]);

    expect(answers.map(({ statusCode }) => statusCode)).toEqual(
      expect.arrayContaining([201, 409]),
    );
  });

  it('knows no wrong code and no started game', async () => {
    const { code, match } = await lobby();
    const wrongCode = code === '000000' ? '000001' : '000000';
    const wrong = await join(guest, wrongCode);
    await api.database
      .update(matches)
      .set({ code: null, status: 'playing' })
      .where(eq(matches.id, match.id));
    const started = await join(guest, code);

    for (const response of [wrong, started]) {
      expect(response.statusCode).toBe(404);
      expect(response.json()).toMatchObject({ code: 'CODE_NOT_FOUND' });
    }
  });

  it.each(['12345', '1234567', 'abcdef'])('refuses code %s', async (code) => {
    expect((await join(guest, code)).statusCode).toBe(400);
  });

  it('allows 10 tries to join a minute', async () => {
    const tryIt = async () => (await join(guest, '000000')).statusCode;
    const answers = await Promise.all(Array.from({ length: 10 }, tryIt));

    expect(answers).not.toContain(429);
    expect(await tryIt()).toBe(429);
  });

  it('draws again when another lobby has the code', async () => {
    const codes = ['123456', '123456', '654321'];
    const draw = () => codes.shift() ?? '';
    await createMatch(api.database, host.player.id, draw);
    const second = await createMatch(api.database, guest.player.id, draw);

    expect((await liveMatch(second)).state.code).toBe('654321');
  });
});

describe('in the lobby', () => {
  it('gives each color to one person', async () => {
    const { match } = await lobby(guest);
    await match.pickColor(host.player.id, 'RED');
    await match.pickColor(guest.player.id, 'RED');

    expect(match.state.people.map(({ color }) => color)).toEqual(['RED', null]);
    expect(match.state.version).toBe(2);
  });

  it('lets only the host remove a person, for good', async () => {
    const { code, match } = await lobby(guest);
    await match.removePlayer(guest.player.id, host.player.id);
    await match.removePlayer(host.player.id, host.player.id);
    expect(names(match.state)).toEqual(['Kabir', 'Rohan']);

    await match.removePlayer(host.player.id, guest.player.id);
    expect(names(match.state)).toEqual(['Kabir']);
    expect(await currentOf(guest)).toBeNull();
    const again = await join(guest, code);
    expect(again.statusCode).toBe(403);
    expect(again.json()).toMatchObject({ code: 'REMOVED' });
  });

  it('frees the seat of one who leaves', async () => {
    const { code, match } = await lobby(guest);
    await match.leave(guest.player.id);

    expect(names(match.state)).toEqual(['Kabir']);
    expect((await join(guest, code)).statusCode).toBe(200);
  });

  it('ends for everyone as its host leaves', async () => {
    const { code, match } = await lobby(guest);
    const link = testLink();
    match.connect(guest.player.id, link);
    await match.leave(host.player.id);

    expect(link.closedWith).toEqual([closeCodes.left]);
    expect(await api.liveMatches.find(match.id)).toBeUndefined();
    expect(await currentOf(guest)).toBeNull();
    expect((await join(guest, code)).statusCode).toBe(404);
  });

  it('tells Home who hosts it and that it has not started', async () => {
    const { match } = await lobby(guest);
    const current = async ({ token }: Guest) =>
      (await api.call({ token, url: '/matches/current' })).json<unknown>();

    expect(await current(host)).toEqual({
      isHost: true,
      isStarted: false,
      matchId: match.id,
    });
    expect(await current(guest)).toMatchObject({ isHost: false });
  });

  it('is deleted as the last person leaves', async () => {
    const { code, match } = await lobby();
    await match.leave(host.player.id);

    expect(await api.liveMatches.find(match.id)).toBeUndefined();
    expect((await join(guest, code)).statusCode).toBe(404);
  });

  it('is given up over HTTP, and a second time changes nothing', async () => {
    const { match } = await lobby(guest);
    const giveUp = async () =>
      api.call({
        method: 'DELETE',
        token: guest.token,
        url: '/matches/current',
      });

    expect((await giveUp()).statusCode).toBe(204);
    expect(names(match.state)).toEqual(['Kabir']);
    expect(await currentOf(guest)).toBeNull();
    expect((await giveUp()).statusCode).toBe(204);
  });

  it('is left by a person who deletes their profile', async () => {
    const { match } = await lobby(guest);
    const response = await api.call({
      method: 'DELETE',
      token: guest.token,
      url: '/players/me',
    });

    expect(response.statusCode).toBe(204);
    expect(names(match.state)).toEqual(['Kabir']);
  });

  it('shows a new name, and tells who listens', async () => {
    const { match } = await lobby(guest);
    const link = testLink();
    match.connect(host.player.id, link);
    const rename = async (name: string) =>
      api.call({
        method: 'PATCH',
        payload: { name },
        token: guest.token,
        url: '/players/me',
      });
    await rename('Navya');

    expect(link.messages.at(-1)).toMatchObject({
      people: [{ name: 'Kabir' }, { name: 'Navya' }],
    });
  });

  it('passes the host on when the 60 seconds end during an action', async () => {
    const { match } = await lobby(guest);
    const link = testLink();
    match.connect(guest.player.id, testLink());
    match.connect(host.player.id, link);
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    match.disconnect(host.player.id, link);
    const picked = match.pickColor(guest.player.id, 'RED');
    vi.advanceTimersByTime(60_000);
    await picked;
    // Waits for all that is queued.
    await match.rename(guest.player.id, 'Rohan');

    expect(match.state.hostId).toBe(guest.player.id);
  });

  it('is the same after the server restarts', async () => {
    const { match } = await lobby(guest);
    await match.pickColor(guest.player.id, 'BLUE');
    await match.removePlayer(host.player.id, guest.player.id);
    const restarted = createLiveMatches(api.database, testLogger);
    const [first, second] = await Promise.all([
      restarted.find(match.id),
      restarted.find(match.id),
    ]);

    expect(first).toBe(second);
    expect(first?.state).toEqual(match.state);
  });

  it('changes nothing and tells nobody when a save fails', async () => {
    const { match } = await lobby(guest);
    const link = testLink();
    match.connect(host.player.id, link);
    const before = match.state;
    // Another writer got there first.
    await api.database.update(matches).set({ version: 9 });

    await expect(match.pickColor(host.player.id, 'RED')).rejects.toThrow(
      'nothing was saved',
    );
    expect(match.state).toBe(before);
    expect(link.messages).toHaveLength(1);
    // The queue goes on.
    await api.database.update(matches).set({ version: before.version });
    await match.pickColor(host.player.id, 'RED');
    expect(link.messages).toHaveLength(2);
  });
});
