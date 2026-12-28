import { createLogger } from '../lib/logger';

// Quiet, unless the process is about to stop.
export const testLogger = createLogger({
  LOG_LEVEL: 'fatal',
  NODE_ENV: 'test',
});
