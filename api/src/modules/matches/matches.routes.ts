import type { Database } from '../../db';
import type { LiveMatches } from './live-matches';
import type { FastifyPluginCallback } from 'fastify';

import { z } from 'zod';

import { parseInput } from '../../lib/parse-input';
import { provenLimit } from '../../plugins/integrity';
import { codeLength } from './match-code';
import {
  createMatch,
  currentMatch,
  joinMatch,
  leaveMatch,
} from './matches.service';

const joinBody = z.object({
  code: z.string().length(codeLength).regex(/^\d+$/),
});

export const matchesRoutes: FastifyPluginCallback<{
  database: Database;
  liveMatches: LiveMatches;
}> = (fastify, { database, liveMatches }, done) => {
  fastify.post(
    '/',
    // One address only, with no second one that ends in a slash and counts on its own.
    { ...provenLimit, prefixTrailingSlash: 'no-slash' },
    async (request, reply) => {
      const matchId = await createMatch(database, request.session.player.id);
      return reply.code(201).send({ matchId });
    },
  );

  fastify.post('/join', provenLimit, async (request) => {
    const { code } = parseInput(joinBody, request.body);
    const { player } = request.session;
    return {
      matchId: await joinMatch(database, liveMatches, player, code),
    };
  });

  fastify.get('/current', async (request) =>
    currentMatch(database, request.session.player.id),
  );

  fastify.delete('/current', async (request, reply) => {
    await leaveMatch(database, liveMatches, request.session.player.id);
    return reply.code(204).send();
  });
  done();
};
