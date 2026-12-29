import type { DecodeToken } from '../modules/integrity/google-decoder';
import type { Problem } from '../modules/integrity/verdict';
import type {
  FastifyInstance,
  FastifyRequest,
  RouteShorthandOptions,
} from 'fastify';

import { createHash } from 'node:crypto';

import { AppError } from '../lib/errors';
import { strictLimit, tooManyRequests } from '../lib/per-minute';
import { findProblem } from '../modules/integrity/verdict';

declare module 'fastify' {
  interface FastifyRequest {
    // The body as it came, which is what the app's proof is made for.
    rawBody: string;
  }
  interface FastifyContextConfig {
    needsProof?: boolean;
  }
}

// Far more than any request of the game sends.
const maxBodyBytes = 10_000;

// The route option of what only the real app may ask, at the tight limit, so junk cannot use up Google's daily quota quickly.
export const provenLimit: Pick<RouteShorthandOptions, 'config'> = {
  config: { ...strictLimit.config, needsProof: true },
};

const refusals: Record<Problem['code'], () => AppError> = {
  INTEGRITY_FAILED: () =>
    new AppError('INTEGRITY_FAILED', 'Install Ludo from Google Play', 403),
  INTEGRITY_UNAVAILABLE: () =>
    new AppError(
      'INTEGRITY_UNAVAILABLE',
      'The app could not be checked, try again later',
      503,
    ),
  PHONE_ONLY: () =>
    new AppError('PHONE_ONLY', 'Online play needs a phone or tablet', 403),
  RISKY_APP: () =>
    new AppError('RISKY_APP', 'A risky app is on this phone', 403),
  TOO_MANY_REQUESTS: tooManyRequests,
};

async function requireProof(
  decodeToken: DecodeToken,
  request: FastifyRequest,
): Promise<void> {
  const { headers, ip, log, method, rawBody, routeOptions, url } = request;
  // The route, never the address as typed.
  const about = { route: routeOptions.url, ip };
  const token = headers['x-integrity-token'];
  let problem: Problem | undefined = {
    code: 'INTEGRITY_FAILED',
    field: 'no token',
  };
  if (typeof token === 'string' && token !== '') {
    const requestHash = createHash('sha256')
      .update(`${method}\n${url}\n${rawBody}`)
      .digest('hex');
    try {
      problem = findProblem(await decodeToken(token), requestHash);
    } catch (error) {
      // The message only, as the error of a Google client can carry the signed request.
      log.error(
        { ...about, reason: String(error) },
        'Integrity check could not run',
      );
      throw refusals.INTEGRITY_UNAVAILABLE();
    }
  }
  if (problem) {
    const refusal = refusals[problem.code]();
    // An error when nobody may pass, as with a verdict that Play Console has off.
    log[refusal.statusCode < 500 ? 'warn' : 'error'](
      { ...about, problem: problem.field },
      'Integrity check failed',
    );
    throw refusal;
  }
}

// Routes of this scope marked with `needsProof` need a proof of Google Play that the request is from the real app (docs/ONLINE.md). With no decoder, as outside production, nothing is checked.
export function addProofGuard(
  fastify: FastifyInstance,
  decodeToken: DecodeToken | undefined,
): void {
  if (!decodeToken) {
    return;
  }
  const parseJson = fastify.getDefaultJsonParser('error', 'error');
  fastify.decorateRequest('rawBody', '');
  fastify.removeContentTypeParser('application/json');
  fastify.addContentTypeParser<string>(
    'application/json',
    { parseAs: 'string', bodyLimit: maxBodyBytes },
    (request, body, done) => {
      request.rawBody = body;
      void parseJson(request, body, done);
    },
  );
  // `preValidation` comes after `onRequest`, where the rate limits run, and has the body. It runs before the hooks of the scopes inside, such as the one that reads the session.
  fastify.addHook('preValidation', async (request) => {
    if (request.routeOptions.config.needsProof === true) {
      await requireProof(decodeToken, request);
    }
  });
}
