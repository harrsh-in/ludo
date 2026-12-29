import { JWT } from 'google-auth-library';
import { afterEach, expect, it, vi } from 'vitest';

import { createGoogleDecoder } from './google-decoder';

vi.mock('google-auth-library', () => ({
  JWT: vi.fn(
    class {
      getAccessToken = async () => Promise.resolve({ token: 'access' });
    },
  ),
}));

const decode = async (token: string) =>
  createGoogleDecoder({ client_email: 'a@example.com', private_key: 'k' })(
    token,
  );
const answerWith = (answer: () => Promise<Response>) => {
  const fetching = vi.fn<typeof fetch>(answer);
  vi.stubGlobal('fetch', fetching);
  return fetching;
};
const reply = async (body: string, status = 200) =>
  Promise.resolve(new Response(body, { status }));

afterEach(() => vi.unstubAllGlobals());

it('does not wait for ever for an access token or an answer', async () => {
  const timeLimit = vi.spyOn(AbortSignal, 'timeout');
  const fetching = answerWith(async () => reply('', 400));
  await decode('token');

  expect(JWT).toHaveBeenCalledWith(
    expect.objectContaining({ transporterOptions: { timeout: 2000 } }),
  );
  expect(timeLimit).toHaveBeenCalledWith(5000);
  expect(fetching.mock.calls[0]?.[1]?.signal).toBe(
    timeLimit.mock.results[0]?.value,
  );
  timeLimit.mockRestore();
});

it('gives what Google read from a token', async () => {
  const payload = { appIntegrity: {} };
  answerWith(async () =>
    reply(JSON.stringify({ tokenPayloadExternal: payload })),
  );
  expect(await decode('token')).toEqual(payload);
});

it('gives null for a token Google did not make', async () => {
  answerWith(async () => reply('', 400));
  expect(await decode('token')).toBeNull();
});

it.each([
  ['an error', async () => reply('', 429)],
  ['an odd answer', async () => reply('{}')],
  ['no answer in time', async () => Promise.reject(new Error('timeout'))],
])('throws on %s', async (_name, answer) => {
  answerWith(answer);
  await expect(decode('token')).rejects.toThrow();
});
