import type { onRequestHookHandler } from 'fastify';

import { AppError } from '../lib/errors';

// The oldest app this server still answers (docs/ONLINE.md). Raise it when an old app can no longer play.
const minimumProtocol = 1;

export const requireProtocol: onRequestHookHandler = (
  request,
  _reply,
  done,
) => {
  const isCurrent =
    Number(request.headers['x-ludo-protocol']) >= minimumProtocol;
  done(
    isCurrent
      ? undefined
      : new AppError('UPDATE_REQUIRED', 'Please update the app', 426),
  );
};
