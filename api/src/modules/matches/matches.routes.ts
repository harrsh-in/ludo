import type { Database } from '../../db';
import type { LiveMatches } from './live-matches';
import type { FastifyPluginCallback } from 'fastify';

import { z } from 'zod';

import { parseInput } from '../../lib/parse-input';
import { strictLimit } from '../../lib/per-minute';
import { codeLength } from './match-code';
import { createMatch, joinMatch, leaveMatch } from './matches.service';
import { openMatchId } from './open-match';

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
    { ...strictLimit, prefixTrailingSlash: 'no-slash' },
    async (request, reply) => {
      const matchId = await createMatch(database, request.session.player.id);
      return reply.code(201).send({ matchId });
    },
  );

  fastify.post('/join', strictLimit, async (request) => {
    const { code } = parseInput(joinBody, request.body);
    const { player } = request.session;
    return {
      matchId: await joinMatch(database, liveMatches, player, code),
    };
  });

  fastify.get('/current', async (request) => ({
    matchId: await openMatchId(database, request.session.player.id),
  }));

  fastify.delete('/current', async (request, reply) => {
    await leaveMatch(database, liveMatches, request.session.player.id);
    return reply.code(204).send();
  });
  done();
};
