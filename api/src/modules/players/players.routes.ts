import type { Database } from '../../db';
import type { LiveMatches } from '../matches/live-matches';
import type { FastifyPluginCallback } from 'fastify';

import { z } from 'zod';

import { parseInput } from '../../lib/parse-input';
import { provenEraseLimit, provenLimit } from '../../plugins/integrity';
import { playerName } from './player';
import { createPlayer, deletePlayer, renamePlayer } from './players.service';

const nameBody = z.object({ name: playerName });

// Open to anyone, as it is how a person gets a token.
export const signUpRoutes: FastifyPluginCallback<{ database: Database }> = (
  fastify,
  { database },
  done,
) => {
  fastify.post('/players', provenLimit, async (request, reply) => {
    const { name } = parseInput(nameBody, request.body);
    return reply.code(201).send(await createPlayer(database, name));
  });
  done();
};

export const playersRoutes: FastifyPluginCallback<{
  database: Database;
  liveMatches: LiveMatches;
}> = (fastify, { database, liveMatches }, done) => {
  fastify.get('/me', (request) => ({ player: request.session.player }));

  fastify.patch('/me', async (request) => {
    const { name } = parseInput(nameBody, request.body);
    const { id } = request.session.player;
    return { player: await renamePlayer(database, liveMatches, id, name) };
  });

  fastify.delete('/me', provenEraseLimit, async (request, reply) => {
    await deletePlayer(database, liveMatches, request.session.player.id);
    return reply.code(204).send();
  });
  done();
};
