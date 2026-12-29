import { expect, it } from 'vitest';

import { buildTestApp } from '../test/build-test-app';

it('answers an address nobody has with a code too', async () => {
  const { app } = buildTestApp();
  const response = await app.inject('/nowhere');

  expect(response.statusCode).toBe(404);
  expect(response.json()).toMatchObject({ code: 'NOT_FOUND' });
  await app.close();
});

it('hides the text of an unexpected error', async () => {
  const { app } = buildTestApp();
  app.get('/broken', () => {
    throw new Error('insert into users values (asha@example.com)');
  });
  const response = await app.inject('/broken');

  expect(response.statusCode).toBe(500);
  expect(response.json()).toEqual({
    code: 'INTERNAL_ERROR',
    message: 'Something went wrong',
  });
  await app.close();
});
