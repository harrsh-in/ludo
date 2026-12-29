import type { Database } from '../db';
import type { Session } from '../modules/sessions/sessions.service';
import type { FastifyInstance, FastifyRequest } from 'fastify';

import { AppError } from '../lib/errors';
import { findSession } from '../modules/sessions/sessions.service';

declare module 'fastify' {
  interface FastifyRequest {
    session: Session;
  }
}

const signedOut = () => new AppError('SIGNED_OUT', 'Please sign in again', 401);

// The session of the token of a request, or undefined when it sends none. A token nobody has is refused.
export async function requestSession(
  database: Database,
  { headers }: FastifyRequest,
): Promise<Session | undefined> {
  const { authorization } = headers;
  if (authorization === undefined) {
    return undefined;
  }
  const [scheme, token] = authorization.split(' ');
  const session =
    scheme === 'Bearer' && token !== undefined
      ? await findSession(database, token)
      : undefined;
  if (!session) {
    throw signedOut();
  }
  return session;
}

// Every route of this scope needs a signed in player.
export function addSessionGuard(fastify: FastifyInstance, database: Database) {
  fastify.decorateRequest('session');
  // `preValidation` comes after `onRequest`, where the rate limit of a route runs, and after the proof check of the scope around this one, so a request that either refuses never reaches the database.
  fastify.addHook('preValidation', async (request) => {
    const session = await requestSession(database, request);
    if (!session) {
      throw signedOut();
    }
    request.setDecorator('session', session);
  });
}
