import type { Database } from '../../db';
import type { LiveMatches } from '../matches/live-matches';
import type { FastifyPluginCallback } from 'fastify';

import { endSession } from './sessions.service';

export const sessionsRoutes: FastifyPluginCallback<{
  database: Database;
  liveMatches: LiveMatches;
}> = (fastify, { database, liveMatches }, done) => {
  fastify.delete('/current', async (request, reply) => {
    const { tokenHash } = request.session;
    await endSession(database, tokenHash);
    await liveMatches.signOut(tokenHash);
    return reply.code(204).send();
  });
  done();
};
