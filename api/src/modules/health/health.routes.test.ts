import { describe, expect, it } from 'vitest';

import { buildTestApp } from '../../test/build-test-app';
import { createTestDatabase } from '../../test/test-database';

describe('GET /health', () => {
  it('works until Postgres stops, and has a limit', async () => {
    const { client, database } = await createTestDatabase();
    const { app } = buildTestApp({ database });
    const readStatus = async () => (await app.inject('/health')).statusCode;

    expect(await readStatus()).toBe(200);
    await client.close();
    expect(await readStatus()).toBe(500);

    await Promise.all(Array.from({ length: 28 }, readStatus));
    expect(await readStatus()).toBe(429);
    await app.close();
  });
});
