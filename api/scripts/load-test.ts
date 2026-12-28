// Plays many games at once against an API on this computer, and reports how it held up. It refuses any other server, the live one included. How to run it: README.md.
import type { ServerMessage } from '../src/modules/matches/match-messages';

import { execFile } from 'node:child_process';
import { setTimeout as sleep } from 'node:timers/promises';
import { parseArgs, promisify } from 'node:util';

import { z } from 'zod';

import { activeSeat, legalMoves } from '../src/engine/ludo-match';
import { delay, pickOne } from '../src/engine/secure-random';
import { stepTimes } from '../src/engine/step-times';

const requestTimeoutMs = 10_000;
const sampleEveryMs = 5000;
// How many games are set up at once.
const batchSize = 20;
const colors = ['RED', 'GREEN'] as const;

const { values: options } = parseArgs({
  options: {
    address: { type: 'string', default: 'http://127.0.0.1:8011' },
    // Whose CPU and memory are measured.
    containers: {
      type: 'string',
      default: 'ludo-load-api,ludo-local-postgres',
    },
    matches: { type: 'string', default: '50' },
    seconds: { type: 'string', default: '60' },
  },
});
const address = new URL(options.address);
if (!['127.0.0.1', 'localhost'].includes(address.hostname)) {
  throw new Error('The load test runs against this computer only.');
}
const matchCount = Number(options.matches);
const seconds = Number(options.seconds);

interface Caller {
  // Each fake person has an address of their own, so the rate limits count them apart.
  forwardedFor: string;
  token?: string;
}

interface FakePlayer extends Caller {
  playerId: string;
  token: string;
}

const headersOf = ({ forwardedFor, token }: Caller) => ({
  'x-forwarded-for': forwardedFor,
  'x-ludo-protocol': '1',
  ...(token !== undefined && { authorization: `Bearer ${token}` }),
});

async function call(
  method: string,
  path: string,
  caller: Caller,
  body?: object,
): Promise<unknown> {
  const response = await fetch(new URL(path, address), {
    method,
    headers: {
      ...headersOf(caller),
      ...(body && { 'content-type': 'application/json' }),
    },
    ...(body && { body: JSON.stringify(body) }),
    signal: AbortSignal.timeout(requestTimeoutMs),
  });
  if (response.status === 429) {
    throw new Error(
      'The API did not take the fake addresses. Run it in Docker, so it sees a private address in front of it (README.md).',
    );
  }
  if (!response.ok) {
    throw new Error(`${method} ${path} answered ${response.status}`);
  }
  return response.status === 204 ? undefined : response.json();
}

const signedUp = z.object({
  player: z.object({ id: z.string() }),
  token: z.string(),
});
const created = z.object({ matchId: z.string() });
const serverMessage = z.custom<ServerMessage>();

async function signUp(index: number): Promise<FakePlayer> {
  const forwardedFor = `10.${Math.floor(index / 65_536)}.${Math.floor(index / 256) % 256}.${index % 256}`;
  const { player, token } = signedUp.parse(
    await call('POST', '/players', { forwardedFor }, { name: 'Kabir' }),
  );
  return { forwardedFor, playerId: player.id, token };
}

const tally = {
  answerTimes: [] as number[],
  errors: 0,
  playing: 0,
  closed: 0,
};
const sockets: WebSocket[] = [];
let isOver = false;

// The socket of one person, who picks a color, starts as the host, and taps when due, after a moment as a person would.
function open(
  player: FakePlayer,
  matchId: string,
  seat: 0 | 1,
  onCode: (code: string) => void = () => undefined,
): void {
  const socket = new WebSocket(
    new URL(`/matches/${matchId}/socket`, address.href.replace('http', 'ws')),
    { headers: headersOf(player) },
  );
  sockets.push(socket);
  const send = (message: object) => {
    if (!isOver && socket.readyState === WebSocket.OPEN) {
      socket.send(JSON.stringify(message));
    }
  };
  let tapped = { at: 0, isAnswered: true, version: -1 };
  let hasStarted = false;
  socket.addEventListener('close', () => {
    if (!isOver) {
      tally.closed += 1;
    }
  });
  socket.addEventListener('message', (event) => {
    const message = serverMessage.parse(JSON.parse(String(event.data)));
    if (message.type === 'error') {
      tally.errors += 1;
      return;
    }
    const color = message.people.find(
      (person) => person.playerId === player.playerId,
    )?.color;
    if (message.type === 'lobby') {
      onCode(message.code ?? '');
      if (color === null) {
        send({ color: colors[seat], type: 'pickColor' });
      } else if (
        seat === 0 &&
        message.people.length === colors.length &&
        message.people.every((person) => person.color !== null)
      ) {
        send({ type: 'start' });
      }
      return;
    }
    const { match, phase, version, waitMs } = message;
    if (seat === 0 && !hasStarted) {
      hasStarted = true;
      tally.playing += 1;
    }
    if (!tapped.isAnswered && version > tapped.version) {
      tapped.isAnswered = true;
      tally.answerTimes.push(performance.now() - tapped.at);
    }
    const isDue =
      waitMs === null &&
      phase !== 'gameOver' &&
      activeSeat(match).color === color &&
      version > tapped.version;
    if (!isDue) {
      return;
    }
    tapped = { at: 0, isAnswered: true, version };
    void sleep(delay(stepTimes.botRollWait)).then(() => {
      tapped = { at: performance.now(), isAnswered: false, version };
      send(
        phase === 'waitingForRoll'
          ? { type: 'roll', version }
          : {
              token: pickOne(legalMoves(match).keys()),
              type: 'move',
              version,
            },
      );
    });
  });
}

// A lobby of two people, who then play with two bots. Answers with the two.
async function startMatch(index: number): Promise<FakePlayer[]> {
  const host = await signUp(index * 2);
  const guest = await signUp(index * 2 + 1);
  const { matchId } = created.parse(await call('POST', '/matches', host));
  const code = Promise.withResolvers<string>();
  open(host, matchId, 0, code.resolve);
  await call('POST', '/matches/join', guest, { code: await code.promise });
  open(guest, matchId, 1);
  return [host, guest];
}

// [action] for each of [all], a batch at a time.
async function inBatches<Input, Done>(
  all: readonly Input[],
  action: (one: Input) => Promise<Done>,
  done: Done[] = [],
): Promise<Done[]> {
  if (done.length === all.length) {
    return done;
  }
  const batch = all.slice(done.length, done.length + batchSize);
  return inBatches(all, action, [
    ...done,
    ...(await Promise.all(batch.map(async (one) => action(one)))),
  ]);
}

const run = promisify(execFile);
// The highest CPU and memory seen of each container.
const peaks = new Map<
  string,
  { cpu: number; memory: string; percent: number }
>();

async function sample(container: string): Promise<void> {
  const { stdout } = await run(
    'docker',
    [
      'stats',
      '--no-stream',
      '--format',
      '{{.CPUPerc}};{{.MemPerc}};{{.MemUsage}}',
      container,
    ],
    { timeout: requestTimeoutMs },
  );
  const [cpu = '', percent = '', memory = ''] = stdout.trim().split(';');
  const peak = peaks.get(container) ?? { cpu: 0, memory: '', percent: 0 };
  const isHigher = Number.parseFloat(percent) > peak.percent;
  peaks.set(container, {
    cpu: Math.max(peak.cpu, Number.parseFloat(cpu)),
    memory: isHigher ? memory : peak.memory,
    percent: isHigher ? Number.parseFloat(percent) : peak.percent,
  });
}

async function watch(until: number): Promise<void> {
  if (Date.now() < until) {
    await Promise.all(options.containers.split(',').map(sample));
    await sleep(sampleEveryMs);
    return watch(until);
  }
}

const indexes = [...Array.from({ length: matchCount }).keys()];
const players = (await inBatches(indexes, startMatch)).flat();
// Only the time with every game running is measured.
tally.answerTimes = [];
await watch(Date.now() + seconds * 1000);
isOver = true;

const sorted = tally.answerTimes.toSorted((left, right) => left - right);
const at = (share: number) =>
  Math.round(sorted[Math.floor((sorted.length - 1) * share)] ?? 0);
console.info(
  `Games: ${tally.playing} of ${matchCount} playing for ${seconds} s`,
);
console.info(
  `Taps answered: ${sorted.length}. Answer time in ms: half ${at(0.5)}, 95 of 100 ${at(0.95)}, worst ${at(1)}`,
);
console.info(`Error messages: ${tally.errors}. Sockets lost: ${tally.closed}`);
for (const [container, { cpu, memory, percent }] of peaks) {
  console.info(
    `${container}: peak CPU ${cpu}%, peak memory ${memory} (${percent}%)`,
  );
}

// Takes the fake profiles and their games out of the database again.
for (const socket of sockets) {
  socket.close();
}
await inBatches(players, async (player) =>
  call('DELETE', '/players/me', player),
);
