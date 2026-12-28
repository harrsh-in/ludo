import { DrizzleQueryError } from 'drizzle-orm/errors';
import { expect, it } from 'vitest';

import { serializeError } from './logger';

it('leaves the saved values out of a logged database error', () => {
  const error = new DrizzleQueryError(
    'insert into users',
    ['password-hash'],
    // What Postgres says when two sign-ups with one email come at the same time.
    Object.assign(new Error('duplicate key'), {
      detail: 'Key (email)=(asha@example.com) already exists.',
    }),
  );
  const logged = JSON.stringify(serializeError(error));

  expect(logged).toContain('duplicate key');
  expect(logged).not.toContain('password-hash');
  expect(logged).not.toContain('asha@example.com');
});
