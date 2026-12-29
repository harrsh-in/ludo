import type { DecodeToken } from '../modules/integrity/google-decoder';
import type { Problem } from '../modules/integrity/verdict';
import type {
  FastifyInstance,
  FastifyRequest,
  RouteShorthandOptions,
} from 'fastify';

import { createHash } from 'node:crypto';

import { AppError } from '../lib/errors';
import { strictLimit } from '../lib/per-minute';
import { findProblem, maxAgeMs } from '../modules/integrity/verdict';

declare module 'fastify' {
  interface FastifyRequest {
    // The body as it came, which is what the app's proof is made for.
    rawBody: string;
  }
  interface FastifyContextConfig {
    needsProof?: boolean;
    needsStrong?: boolean;
  }
}

// Far more than any request of the game sends.
const maxBodyBytes = 10_000;
// How often one address can have Google asked in a day, so that one client cannot use up the daily quota, which all players share.
const maxChecksPerDay = 200;

// The route option of what only the real app may ask, at the tight limit, so junk cannot use up Google's daily quota quickly.
export const provenLimit: Pick<RouteShorthandOptions, 'config'> = {
  config: { ...strictLimit.config, needsProof: true },
};
// The same for what erases a profile, which also needs strong integrity (user choice).
export const provenEraseLimit: Pick<RouteShorthandOptions, 'config'> = {
  config: { ...provenLimit.config, needsStrong: true },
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
  OLD_SECURITY_UPDATE: () =>
    new AppError(
      'OLD_SECURITY_UPDATE',
      'The phone needs a security update',
      403,
    ),
  OVERLAY_APP: () =>
    new AppError('OVERLAY_APP', 'An app can draw over the screen', 403),
  PHONE_ONLY: () =>
    new AppError('PHONE_ONLY', 'Online play needs a phone or tablet', 403),
  PLAY_PROTECT: () =>
    new AppError(
      'PLAY_PROTECT',
      'Play Protect is off or found harmful apps',
      403,
    ),
  RISKY_APP: () =>
    new AppError('RISKY_APP', 'An app can see or control the screen', 403),
  TOO_MANY_CHECKS: () =>
    new AppError('TOO_MANY_CHECKS', 'Too many tries, try again later', 429),
};

const sha256 = (content: string) =>
  createHash('sha256').update(content).digest('hex');

// Counted before Google is asked, so neither a used token nor a flood from one address reaches it. The counts are those of the rate limits, so in Redis, but while Redis is down nothing passes.
function createOveruseCheck(fastify: FastifyInstance) {
  const countToken = fastify.createRateLimit({
    max: 1,
    timeWindow: maxAgeMs,
    skipOnError: false,
    keyGenerator: (request) =>
      `proof:${sha256(String(request.headers['x-integrity-token']))}`,
  });
  // By address, as the rate limits count it.
  const countAddress = fastify.createRateLimit({
    max: maxChecksPerDay,
    timeWindow: '1 day',
    skipOnError: false,
  });
  const isOver = async (count: typeof countToken, request: FastifyRequest) => {
    const counted = await count(request);
    return !counted.isAllowed && counted.isExceeded;
  };

  return async (request: FastifyRequest): Promise<Problem | undefined> => {
    if (await isOver(countToken, request)) {
      return { code: 'INTEGRITY_FAILED', field: 'used token' };
    }
    return (await isOver(countAddress, request))
      ? { code: 'TOO_MANY_CHECKS', field: 'ip' }
      : undefined;
  };
}

async function requireProof(
  decodeToken: DecodeToken,
  findOveruse: ReturnType<typeof createOveruseCheck>,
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
    try {
      problem =
        (await findOveruse(request)) ??
        findProblem(
          await decodeToken(token),
          sha256(`${method}\n${url}\n${rawBody}`),
          routeOptions.config.needsStrong,
        );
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

// Routes of this scope marked with `needsProof` need a proof of Google Play that the request is from the real app (docs/ONLINE.md). With no decoder, as outside production, nothing is checked. The scope must have the rate limiter.
export function addProofGuard(
  fastify: FastifyInstance,
  decodeToken: DecodeToken | undefined,
): void {
  if (!decodeToken) {
    return;
  }
  const findOveruse = createOveruseCheck(fastify);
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
      await requireProof(decodeToken, findOveruse, request);
    }
  });
}
