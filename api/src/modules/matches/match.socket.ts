import type { Link } from './connections';
import type { LiveMatch } from './live-match';
import type { LiveMatches } from './live-matches';
import type { ClientMessage, ServerMessage } from './match-messages';
import type { WebSocket } from '@fastify/websocket';
import type { FastifyPluginCallback, FastifyRequest } from 'fastify';

import { z } from 'zod';

import { AppError } from '../../lib/errors';
import { parseInput } from '../../lib/parse-input';
import { clientMessage, closeCodes } from './match-messages';

declare module 'fastify' {
  interface FastifyRequest {
    liveMatch: LiveMatch;
  }
}

// At most this many messages in this time (docs/ONLINE.md).
const messageLimit = 20;
const messageWindowMs = 10_000;
const pingEveryMs = 30_000;

const matchParams = z.object({ matchId: z.uuid() });

// A phone that went away without a word never answers the ping.
function keepAlive(socket: WebSocket): void {
  let isAlive = true;
  const heartbeat = setInterval(() => {
    if (!isAlive) {
      socket.terminate();
      return;
    }
    isAlive = false;
    socket.ping();
  }, pingEveryMs);
  socket.on('pong', () => {
    isAlive = true;
  });
  socket.on('close', () => {
    clearInterval(heartbeat);
  });
}

function parseMessage(text: string): ClientMessage {
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch {
    // Left undefined, which the schema refuses.
  }
  return parseInput(clientMessage, json);
}

// The seat comes from the login, never from the message.
async function act(
  match: LiveMatch,
  playerId: string,
  message: ClientMessage,
): Promise<void> {
  switch (message.type) {
    case 'pickColor': {
      return match.pickColor(playerId, message.color);
    }
    case 'start': {
      return match.start(playerId);
    }
    case 'roll': {
      return match.roll(playerId, message.version);
    }
    case 'move': {
      return match.move(playerId, message.version, message.token);
    }
    case 'removePlayer': {
      return match.removePlayer(playerId, message.playerId);
    }
    case 'leave': {
      return match.leave(playerId);
    }
    case 'playAgain': {
      return match.playAgain(playerId);
    }
  }
}

function serve(socket: WebSocket, request: FastifyRequest): void {
  const {
    liveMatch,
    log,
    session: { player, tokenHash },
  } = request;
  const send = (message: ServerMessage) => {
    socket.send(JSON.stringify(message));
  };
  const link: Link = {
    close: (code) => {
      socket.close(code);
    },
    send,
    tokenHash,
  };
  const receive = async (text: string) => {
    try {
      await act(liveMatch, player.id, parseMessage(text));
    } catch (error) {
      if (error instanceof AppError) {
        send({ code: error.code, message: error.message, type: 'error' });
        return;
      }
      log.error({ error }, 'A socket message failed');
    }
  };
  const receivedAt: number[] = [];
  socket.on('message', (payload) => {
    if (socket.readyState !== socket.OPEN) {
      return;
    }
    const now = Date.now();
    receivedAt.push(now);
    const isFlood =
      receivedAt.length > messageLimit &&
      now - (receivedAt.shift() ?? now) < messageWindowMs;
    if (isFlood) {
      socket.close(closeCodes.tooManyMessages);
      return;
    }
    void receive(Buffer.isBuffer(payload) ? payload.toString() : '');
  });
  // Ids only, as names and codes are what people typed.
  const ids = { matchId: liveMatch.id, playerId: player.id };
  socket.on('close', (closeCode) => {
    log.info({ ...ids, closeCode }, 'A socket closed');
    liveMatch.disconnect(player.id, link);
  });
  log.info(ids, 'A socket opened');
  keepAlive(socket);
  liveMatch.connect(player.id, link);
}

export const matchSocketRoutes: FastifyPluginCallback<{
  liveMatches: LiveMatches;
}> = (fastify, { liveMatches }, done) => {
  fastify.decorateRequest('liveMatch');
  fastify.get(
    '/:matchId/socket',
    {
      websocket: true,
      // Before the socket opens: only a person of the match gets one.
      preHandler: async (request) => {
        const params = matchParams.safeParse(request.params);
        const match = params.success
          ? await liveMatches.find(params.data.matchId)
          : undefined;
        if (match?.has(request.session.player.id) !== true) {
          throw new AppError(
            'MATCH_NOT_FOUND',
            'This game does not exist',
            404,
          );
        }
        request.setDecorator('liveMatch', match);
      },
    },
    // The message listener is added at once, with no wait before it, so none is lost.
    serve,
  );
  done();
};
