import type { ServerMessage } from '../modules/matches/match-messages';
import type { Guest } from './test-api';
import type { FastifyInstance } from 'fastify';

import { Socket } from 'node:net';
import { setImmediate } from 'node:timers/promises';

import { vi } from 'vitest';
import { z } from 'zod';

const serverMessage = z.custom<ServerMessage>();

// Waits for real input and output, which the fake timers of a test leave alone. An injected socket closes through a timer with no delay.
export async function until(isDone: () => boolean): Promise<void> {
  if (!isDone()) {
    await vi.advanceTimersByTimeAsync(0);
    await setImmediate();
    return until(isDone);
  }
}

// The socket of a person, as the game opens it.
export async function openSocket(
  app: FastifyInstance,
  { remoteAddress, token }: Pick<Guest, 'remoteAddress' | 'token'>,
  matchId: string,
) {
  const messages: ServerMessage[] = [];
  const closedWith: number[] = [];
  // The injected upgrade has no connection to read the address of the caller from.
  const connection = Object.defineProperty(new Socket(), 'remoteAddress', {
    value: remoteAddress,
  });
  const socket = await app.injectWS(
    `/matches/${matchId}/socket`,
    {
      headers: { authorization: `Bearer ${token}`, 'x-ludo-protocol': '1' },
      socket: connection,
    },
    {
      onInit: (opening) => {
        opening.on('message', (payload) => {
          messages.push(
            serverMessage.parse(
              JSON.parse(Buffer.isBuffer(payload) ? payload.toString() : ''),
            ),
          );
        });
        opening.on('close', (code) => closedWith.push(code));
        // A phone answers a ping by itself. The injected client does not.
        opening.on('ping', (payload) => {
          opening.pong(payload);
        });
      },
    },
  );
  return {
    closedWith,
    messages,
    socket,
    // The phone is gone. The server of an injected socket hears nothing of a polite close.
    drop() {
      socket.terminate();
    },
    // The newest state of the match.
    turn() {
      const turn = messages.findLast((message) => message.type === 'turn');
      if (turn?.type !== 'turn') {
        throw new Error('no turn yet');
      }
      return turn;
    },
    send(message: unknown) {
      socket.send(
        typeof message === 'string' ? message : JSON.stringify(message),
      );
    },
  };
}

export type TestSocket = Awaited<ReturnType<typeof openSocket>>;
