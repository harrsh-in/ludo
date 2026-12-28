import { describe, expect, it } from 'vitest';

import { parseEnv } from './config';

const source = {
  DATABASE_URL: 'postgres://localhost/ludo',
  REDIS_URL: 'redis://localhost',
};

describe('parseEnv', () => {
  it('fills in the defaults', () => {
    expect(parseEnv(source)).toMatchObject({ HOST: '127.0.0.1', PORT: 8000 });
  });

  it('needs the address of the database', () => {
    expect(() => parseEnv({ ...source, DATABASE_URL: undefined })).toThrow(
      'DATABASE_URL',
    );
  });
});
