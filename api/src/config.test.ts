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

  const production = { ...source, NODE_ENV: 'production' };

  it('does not start in production without the Play Integrity key', () => {
    expect(() => parseEnv(production)).toThrow(
      'PLAY_INTEGRITY_SERVICE_ACCOUNT',
    );
  });

  it('reads the key, and keeps a broken one out of the error', () => {
    const key = { client_email: 'a@example.com', private_key: 'secret' };
    const read = (text: string) =>
      parseEnv({ ...production, PLAY_INTEGRITY_SERVICE_ACCOUNT: text });

    expect(read(JSON.stringify(key)).PLAY_INTEGRITY_SERVICE_ACCOUNT).toEqual(
      key,
    );
    expect(() => read('{secret')).toThrow('PLAY_INTEGRITY_SERVICE_ACCOUNT');
    expect(() => read('{secret')).not.toThrow('{secret');
  });

  it('needs the address of the database', () => {
    expect(() => parseEnv({ ...source, DATABASE_URL: undefined })).toThrow(
      'DATABASE_URL',
    );
  });
});
