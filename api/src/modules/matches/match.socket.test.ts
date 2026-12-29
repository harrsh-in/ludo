import type { Match } from '../../engine/ludo-match';
import type { Guest } from '../../test/test-api';
import type { TestSocket } from '../../test/test-socket';

import { eq } from 'drizzle-orm';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { matches, matchPlayers, players, sessions } from '../../db/schemas';
import { botNames } from '../../engine/bot-names';
import { legalMoves } from '../../engine/ludo-match';
import { matchOf } from '../../test/matches';
import { createTestApi } from '../../test/test-api';
import { testLink } from '../../test/test-link';
import { testLogger } from '../../test/test-logger';
import { openSocket, until } from '../../test/test-socket';
import { cleanUp } from './cleanup';
import { createLiveMatches } from './live-matches';

const hourMs = 60 * 60 * 1000;

let api: Awaited<ReturnType<typeof createTestApi>>;
let host: Guest;
let guest: Guest;

beforeEach(async () => {
  api = await createTestApi();
  host = await api.signUp('Kabir');
  guest = await api.signUp('Rohan');
  await api.app.ready();
  vi.useFakeTimers({
    toFake: [
      'setTimeout',
      'clearTimeout',
      'setInterval',
      'clearInterval',
      'Date',
    ],
  });
});
afterEach(async () => {
  vi.useRealTimers();
  await api.close();
});

const bots = ['YELLOW', 'BLUE'] as const;

// A running match of the host (Red) and the guest (Green), loaded from the database as after a restart.
async function running(state: Match = matchOf({ bots })) {
  const [saved] = await api.database
    .insert(matches)
    .values({ hostId: host.player.id, state, status: 'playing' })
    .returning({ id: matches.id });
  const matchId = saved?.id ?? '';
  await api.database.insert(matchPlayers).values([
    { color: 'RED', matchId, playerId: host.player.id },
    { color: 'GREEN', matchId, playerId: guest.player.id },
  ]);
  return matchId;
}

async function seated(matchId: string) {
  const kabir = await openSocket(api.app, host, matchId);
  const rohan = await openSocket(api.app, guest, matchId);
  await until(() => kabir.messages.length === 2 && rohan.messages.length === 1);
  return { kabir, rohan };
}

// Waits until the server has seen every socket close.
const allGone = async () =>
  until(() => api.app.websocketServer.clients.size === 0);

const liveMatch = async (matchId: string) => {
  const match = await api.liveMatches.find(matchId);
  if (!match) {
    throw new Error('no such match');
  }
  return match;
};

// Lets [ms] pass and waits for what [socket] is told then.
async function pass(socket: TestSocket, ms: number) {
  const known = socket.messages.length;
  await vi.advanceTimersByTimeAsync(ms);
  await until(() => socket.messages.length > known);
  return socket.turn();
}

// Sends [message] and waits for what [socket] is told then.
async function tap(socket: TestSocket, message: object) {
  const known = socket.messages.length;
  socket.send(message);
  await until(() => socket.messages.length > known);
  return socket.turn();
}

// Lets the steps that need no tap run.
async function settle(socket: TestSocket): Promise<void> {
  const { phase, waitMs } = socket.turn();
  if (waitMs !== null && phase !== 'gameOver') {
    await pass(socket, waitMs);
    return settle(socket);
  }
}

const activeColor = ({ match }: { match: Match }) =>
  match.seats[match.activeSeatIndex]?.color;

// Plays on, each person tapping when due, until [isDone].
async function play(
  sockets: { kabir: TestSocket; rohan: TestSocket },
  isDone: () => boolean,
): Promise<void> {
  const { kabir, rohan } = sockets;
  await settle(kabir);
  if (isDone()) {
    return;
  }
  const turn = kabir.turn();
  const person = activeColor(turn) === 'RED' ? kabir : rohan;
  const [token] = legalMoves(turn.match).keys();
  await tap(
    person,
    turn.phase === 'waitingForRoll'
      ? { type: 'roll', version: turn.version }
      : { token, type: 'move', version: turn.version },
  );
  await until(() => kabir.turn().version > turn.version);
  return play(sockets, isDone);
}

describe('a game', () => {
  it('starts from the lobby, with bots in the other seats', async () => {
    const created = await api.call({
      method: 'POST',
      token: host.token,
      url: '/matches',
    });
    const { matchId } = created.json<{ matchId: string }>();
    const kabir = await openSocket(api.app, host, matchId);
    await until(() => kabir.messages.length === 1);
    const [lobby] = kabir.messages;
    await api.call({
      method: 'POST',
      payload: { code: lobby?.type === 'lobby' ? lobby.code : '' },
      token: guest.token,
      url: '/matches/join',
    });
    const rohan = await openSocket(api.app, guest, matchId);
    await until(() => rohan.messages.length === 1);

    // Nothing starts without a color for each, or for another than the host.
    kabir.send({ color: 'RED', type: 'pickColor' });
    kabir.send({ type: 'start' });
    rohan.send({ color: 'YELLOW', type: 'pickColor' });
    rohan.send({ type: 'start' });
    await until(() => rohan.messages.length === 3);
    expect(rohan.messages.at(-1)).toMatchObject({ type: 'lobby' });

    const turn = await tap(kabir, { type: 'start' });
    expect(turn).toMatchObject({
      hostId: host.player.id,
      phase: 'waitingForRoll',
    });
    expect(turn.waitMs).toBeGreaterThan(0);
    const { seats } = turn.match;
    expect(seats.map((seat) => seat.type)).toEqual([
      'HUMAN',
      'BOT',
      'HUMAN',
      'BOT',
    ]);
    expect(new Set(seats.map((seat) => seat.displayName))).toEqual(
      new Set(botNames),
    );
    expect((await liveMatch(matchId)).state).toMatchObject({
      code: null,
      status: 'playing',
    });
  });

  it(
    'is played to the end, and played again',
    { timeout: 120_000 },
    async () => {
      const matchId = await running();
      const sockets = await seated(matchId);
      const { kabir, rohan } = sockets;
      await play(sockets, () => kabir.turn().phase === 'gameOver');

      expect(
        new Set(kabir.turn().match.seats.map((seat) => seat.rank)),
      ).toEqual(new Set([1, 2, 3, 4]));
      expect((await liveMatch(matchId)).state.status).toBe('finished');

      rohan.send({ type: 'playAgain' });
      rohan.drop();
      await until(
        () =>
          kabir.messages.at(-1)?.type === 'turn' &&
          kabir.turn().people.some((person) => !person.isOnline),
      );
      kabir.send({ type: 'playAgain' });
      await until(() => kabir.messages.at(-1)?.type === 'lobby');
      const lobby = kabir.messages.at(-1);
      expect(lobby).toMatchObject({
        people: [{ color: 'RED', name: 'Kabir' }],
      });
      expect(lobby?.type === 'lobby' && lobby.code).toMatch(/^\d{6}$/);
    },
  );
});

describe('a tap', () => {
  it('counts once, from the one due, with the right version', async () => {
    const matchId = await running();
    const { kabir, rohan } = await seated(matchId);
    await settle(kabir);
    const due = kabir.turn();
    expect(due).toMatchObject({ timeLeftMs: 20_000, waitMs: null });

    const match = await liveMatch(matchId);
    rohan.send({ type: 'roll', version: due.version });
    kabir.send({ type: 'roll', version: due.version - 1 });
    kabir.send({ token: 0, type: 'move', version: due.version });
    const rolled = await tap(kabir, { type: 'roll', version: due.version });
    kabir.send({ type: 'roll', version: due.version });
    kabir.send({ type: 'roll', version: rolled.version });
    kabir.send('not json');
    await until(() => kabir.messages.at(-1)?.type === 'error');

    expect(rolled.version).toBe(due.version + 1);
    expect(match.state.version).toBe(rolled.version);
    expect(kabir.messages.at(-1)).toMatchObject({ code: 'VALIDATION_ERROR' });
  });

  it('moves only a token that can', async () => {
    const tokens = { RED: [10, 20, -1, -1] };
    const matchId = await running(matchOf({ bots, die: 2, tokens }));
    const { kabir } = await seated(matchId);
    const due = kabir.turn();
    expect(due.phase).toBe('waitingForToken');

    kabir.send({ token: 2, type: 'move', version: due.version });
    kabir.send({ token: 4, type: 'move', version: due.version });
    await until(() => kabir.messages.at(-1)?.type === 'error');
    expect((await liveMatch(matchId)).state.version).toBe(due.version);

    const moving = await tap(kabir, {
      token: 1,
      type: 'move',
      version: due.version,
    });
    expect(moving).toMatchObject({ phase: 'moving', token: 1, waitMs: 300 });
  });

  it('does nothing in a message that is too big', async () => {
    const matchId = await running();
    const { kabir } = await seated(matchId);
    kabir.send({ padding: 'x'.repeat(1100), type: 'leave' });
    await until(() => kabir.closedWith.length > 0);

    expect((await liveMatch(matchId)).state.people).toHaveLength(2);
  });

  it('ends the socket that sends too many', async () => {
    const { kabir } = await seated(await running());
    for (let sent = 0; sent < 21; sent++) {
      kabir.send({ type: 'start' });
    }
    await until(() => kabir.closedWith.length > 0);

    expect(kabir.closedWith).toEqual([1008]);
  });
});

describe('20 seconds', () => {
  it('give the turn to a bot, and the next one waits again', async () => {
    const sockets = await seated(await running());
    const { kabir } = sockets;
    await settle(kabir);
    const late = await pass(kabir, 20_000);
    expect(late).toMatchObject({
      isBotPlaying: true,
      phase: 'rolling',
      timeLeftMs: null,
    });

    // Until the turn has left Red, then on until Red is due again.
    await play(sockets, () => activeColor(kabir.turn()) === 'RED');
    expect(kabir.turn()).toMatchObject({
      isBotPlaying: false,
      timeLeftMs: 20_000,
    });
  });
});

describe('a turn the bot took over', () => {
  it('stays with the bot for its bonus roll too', async () => {
    const { kabir } = await seated(await running(matchOf({ bots, die: 6 })));
    expect(kabir.turn()).toMatchObject({
      phase: 'waitingForToken',
      timeLeftMs: 20_000,
    });
    const moving = await pass(kabir, 20_000);
    const again = await pass(kabir, moving.waitMs ?? 0);

    expect(activeColor(again)).toBe('RED');
    expect(again).toMatchObject({
      isBotPlaying: true,
      phase: 'waitingForRoll',
      timeLeftMs: null,
    });
    expect(again.waitMs).toBeGreaterThan(0);
  });
});

describe('people', () => {
  it('who are one alone cannot start a game', async () => {
    const created = await api.call({
      method: 'POST',
      token: host.token,
      url: '/matches',
    });
    const { matchId } = created.json<{ matchId: string }>();
    const kabir = await openSocket(api.app, host, matchId);
    await until(() => kabir.messages.length === 1);
    kabir.send({ color: 'RED', type: 'pickColor' });
    kabir.send({ type: 'start' });
    await until(() => kabir.messages.length === 2);
    // Waits for all that is queued.
    const match = await liveMatch(matchId);
    await match.rename(host.player.id, 'Kabir');

    expect(match.state.status).toBe('lobby');
  });

  it('who were removed get no socket any more', async () => {
    const matchId = await running();
    const match = await liveMatch(matchId);
    await match.removePlayer(host.player.id, guest.player.id);

    await expect(openSocket(api.app, guest, matchId)).rejects.toThrow('404');
  });

  it('who finished keep their name and stay a person as they leave', async () => {
    const ranks = { GREEN: 1 };
    const tokens = { GREEN: [56, 56, 56, 56] };
    const matchId = await running(matchOf({ bots, ranks, tokens }));
    const match = await liveMatch(matchId);
    await match.leave(guest.player.id);

    expect(match.state.turn?.match.seats[1]).toMatchObject({
      displayName: 'Rohan',
      rank: 1,
      type: 'HUMAN',
    });
  });

  it('who are removed give their seat to a bot, in their own turn too', async () => {
    const matchId = await running();
    const { kabir, rohan } = await seated(matchId);
    await settle(kabir);
    rohan.send({ playerId: host.player.id, type: 'removePlayer' });
    const match = await liveMatch(matchId);
    await match.removePlayer(host.player.id, host.player.id);
    expect(match.state.people).toHaveLength(2);

    const turn = await tap(kabir, {
      playerId: guest.player.id,
      type: 'removePlayer',
    });
    await until(() => rohan.closedWith.length > 0);

    expect(rohan.closedWith).toEqual([4002]);
    expect(turn.people.map((person) => person.name)).toEqual(['Kabir']);
    expect(turn.match.seats[1]?.type).toBe('BOT');
    expect(botNames).toContain(turn.match.seats[1]?.displayName);
    // Red's die still waits for Red.
    expect(turn).toMatchObject({ timeLeftMs: 20_000, waitMs: null });
  });

  it('who leave in their own turn are played by a bot at once', async () => {
    const matchId = await running();
    const { kabir, rohan } = await seated(matchId);
    await settle(kabir);
    const turn = await tap(rohan, { type: 'leave' }).then(() => kabir.turn());
    expect(turn.people).toHaveLength(1);

    const known = rohan.messages.length;
    kabir.send({ type: 'leave' });
    await until(() => kabir.closedWith.length > 0);

    expect(kabir.closedWith).toEqual([4003]);
    expect(rohan.messages).toHaveLength(known);
    // The last one left, so the match is gone.
    expect(await api.liveMatches.find(matchId)).toBeUndefined();
    expect(await api.database.select().from(matches)).toEqual([]);
  });

  it('get a new host at once when the host leaves', async () => {
    const matchId = await running();
    const { kabir, rohan } = await seated(matchId);
    await settle(kabir);
    kabir.send({ type: 'leave' });
    await until(
      () =>
        rohan.messages.at(-1)?.type === 'turn' &&
        rohan.turn().people.length === 1,
    );

    const turn = rohan.turn();
    expect(turn.hostId).toBe(guest.player.id);
    // It was the host's turn, so a bot goes on with it.
    expect(turn.match.seats[0]?.type).toBe('BOT');
    expect(turn.waitMs).toBeGreaterThanOrEqual(800);
  });

  it('get a new host after 60 seconds without the old one', async () => {
    const matchId = await running();
    const { kabir, rohan } = await seated(matchId);
    kabir.drop();
    await until(() => rohan.messages.length === 2);
    const match = await liveMatch(matchId);

    await vi.advanceTimersByTimeAsync(59_000);
    expect(match.state.hostId).toBe(host.player.id);
    await vi.advanceTimersByTimeAsync(1000);
    await until(() => match.state.hostId === guest.player.id);

    // The new host stays it.
    const back = await openSocket(api.app, host, matchId);
    await until(() => back.messages.length > 0);
    expect(back.turn().hostId).toBe(guest.player.id);
  });

  it('who are all away find the match as they left it', async () => {
    const matchId = await running();
    const { kabir, rohan } = await seated(matchId);
    await settle(kabir);
    const { match, version } = kabir.turn();
    kabir.drop();
    rohan.drop();
    await allGone();
    await vi.advanceTimersByTimeAsync(hourMs);

    const back = await openSocket(api.app, host, matchId);
    await until(() => back.messages.length > 0);
    expect(back.turn()).toMatchObject({ match, timeLeftMs: 20_000, version });
  });

  it('who are host but gone start no next game', async () => {
    const matchId = await running();
    await api.database.update(matches).set({ status: 'finished' });
    const match = await liveMatch(matchId);
    match.connect(guest.player.id, testLink());
    await match.playAgain(host.player.id);

    expect(match.state).toMatchObject({ status: 'finished' });
    expect(match.state.people).toHaveLength(2);
  });

  it('who open the match on another phone close the first one', async () => {
    const matchId = await running();
    const first = await openSocket(api.app, host, matchId);
    await openSocket(api.app, host, matchId);
    await until(() => first.closedWith.length > 0);

    expect(first.closedWith).toEqual([4001]);
  });

  it('who delete their profile lose their socket', async () => {
    const { rohan } = await seated(await running());
    await api.call({
      method: 'DELETE',
      token: guest.token,
      url: '/players/me',
    });
    await until(() => rohan.closedWith.length > 0);

    expect(rohan.closedWith).toEqual([4004]);
  });

  it('get no socket for a match they are not in', async () => {
    const matchId = await running();
    const stranger = await api.signUp('Kiara');

    await expect(openSocket(api.app, stranger, matchId)).rejects.toThrow('404');
    await expect(openSocket(api.app, host, 'no-such-match')).rejects.toThrow(
      '404',
    );
  });
});

describe('the server', () => {
  it('keeps the die of a roll through a restart', async () => {
    const matchId = await running();
    const { kabir } = await seated(matchId);
    await settle(kabir);
    const rolled = await tap(kabir, {
      type: 'roll',
      version: kabir.turn().version,
    });
    const restarted = createLiveMatches(api.database, testLogger);
    const match = await restarted.find(matchId);

    expect(match?.state.turn).toMatchObject({
      die: rolled.die,
      match: rolled.after,
    });
  });

  it('tells nobody of a step it cannot save, and tries again', async () => {
    const matchId = await running();
    const { kabir } = await seated(matchId);
    const { version, waitMs } = kabir.turn();
    // Another writer got there first.
    await api.database.update(matches).set({ version: 99 });
    const known = kabir.messages.length;
    await vi.advanceTimersByTimeAsync(waitMs ?? 0);

    expect(kabir.messages).toHaveLength(known);
    await api.database
      .update(matches)
      .set({ version })
      .where(eq(matches.id, matchId));
    expect((await pass(kabir, 1000)).version).toBe(version + 1);
  });

  it('closes the sockets with 1012 as it stops', async () => {
    const { kabir } = await seated(await running());
    await api.liveMatches.stop();
    await until(() => kabir.closedWith.length > 0);

    expect(kabir.closedWith).toEqual([1012]);
  });

  it('ends a socket that answers no ping', async () => {
    const { kabir } = await seated(await running());
    kabir.socket.removeAllListeners('ping');
    await vi.advanceTimersByTimeAsync(30_000);
    await vi.advanceTimersByTimeAsync(30_000);
    await until(() => kabir.closedWith.length > 0);

    expect(kabir.closedWith).toEqual([1006]);
  });

  it('deletes matches left for a day and profiles unused for a year', async () => {
    const matchId = await running();
    const { kabir, rohan } = await seated(matchId);
    // Only the date moves, as no timer of the game has to run here.
    const aDayLater = () => vi.setSystemTime(Date.now() + 25 * hourMs);
    aDayLater();
    await cleanUp(api.database, api.liveMatches);
    expect(await api.database.select().from(matches)).toHaveLength(1);

    kabir.drop();
    rohan.drop();
    await allGone();
    aDayLater();
    await cleanUp(api.database, api.liveMatches);
    expect(await api.database.select().from(matches)).toEqual([]);

    await api.database
      .update(sessions)
      .set({ lastUsedAt: new Date(0) })
      .where(eq(sessions.playerId, host.player.id));
    await cleanUp(api.database, api.liveMatches);
    expect(await api.database.select({ id: players.id }).from(players)).toEqual(
      [{ id: guest.player.id }],
    );
  });
});
