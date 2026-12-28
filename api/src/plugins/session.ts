import type { Database } from '../db';
import type { Session } from '../modules/sessions/sessions.service';
import type { FastifyInstance } from 'fastify';

import { AppError } from '../lib/errors';
import { findSession } from '../modules/sessions/sessions.service';

declare module 'fastify' {
  interface FastifyRequest {
    session: Session;
  }
}

// Every route of this scope needs a signed in player.
export function addSessionGuard(fastify: FastifyInstance, database: Database) {
  fastify.decorateRequest('session');
  // `preParsing` comes after `onRequest`, where the rate limit of a route runs, so a limited request never reaches the database.
  fastify.addHook('preParsing', async (request) => {
    const [scheme, token] = request.headers.authorization?.split(' ') ?? [];
    const session =
      scheme === 'Bearer' && token !== undefined
        ? await findSession(database, token)
        : undefined;
    if (!session) {
      throw new AppError('SIGNED_OUT', 'Please sign in again', 401);
    }
    request.setDecorator('session', session);
  });
}
