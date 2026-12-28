import type { Database } from '../../db';
import type { FastifyPluginCallback } from 'fastify';

import { deleteSession } from './sessions.service';

export const sessionsRoutes: FastifyPluginCallback<{ database: Database }> = (
  fastify,
  { database },
  done,
) => {
  fastify.delete('/current', async (request, reply) => {
    await deleteSession(database, request.session.tokenHash);
    return reply.code(204).send();
  });
  done();
};
