import { DrizzleQueryError } from 'drizzle-orm/errors';
import { expect, it } from 'vitest';

import { serializeError } from './logger';

it('leaves the saved values out of a logged database error', () => {
  const error = new DrizzleQueryError(
    'insert into players',
    ['token-hash'],
    // What Postgres says when two sign ins of one Play Games player come at the same time.
    Object.assign(new Error('duplicate key'), {
      detail: 'Key (play_games_id)=(g123) already exists.',
    }),
  );
  const logged = JSON.stringify(serializeError(error));

  expect(logged).toContain('duplicate key');
  expect(logged).not.toContain('token-hash');
  expect(logged).not.toContain('g123');
});
