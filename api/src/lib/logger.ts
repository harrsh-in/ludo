import type { ApiEnv } from '../config';
import type { Logger } from 'pino';

import { DrizzleQueryError } from 'drizzle-orm/errors';
import { pino, stdSerializers, stdTimeFunctions } from 'pino';

// The message of a Drizzle error holds the query parameters, such as a password hash, so only its cause is logged. The `detail` of a Postgres error holds values too, such as an email that is already taken.
export function serializeError(error: Error): object {
  return {
    ...stdSerializers.err(
      error instanceof DrizzleQueryError && error.cause ? error.cause : error,
    ),
    detail: undefined,
  };
}

export function createLogger({
  LOG_LEVEL: level,
  NODE_ENV: environment,
}: Pick<ApiEnv, 'LOG_LEVEL' | 'NODE_ENV'>): Logger {
  return pino({
    level,
    timestamp: stdTimeFunctions.isoTime,
    formatters: { level: (label) => ({ level: label }) },
    serializers: { err: serializeError, error: serializeError },
    ...(environment === 'development' && {
      transport: { target: 'pino-pretty' },
    }),
  });
}
