import type { ApiEnv } from '../../config';

import { JWT } from 'google-auth-library';
import { z } from 'zod';

import { appPackage } from './verdict';

type ServiceAccount = NonNullable<ApiEnv['PLAY_INTEGRITY_SERVICE_ACCOUNT']>;

// What Google read from a token, or null when it did not make the token. Throws when Google cannot be asked.
export type DecodeToken = (token: string) => Promise<unknown>;

const url = `https://playintegrity.googleapis.com/v1/${appPackage}:decodeIntegrityToken`;
const scope = 'https://www.googleapis.com/auth/playintegrity';

// For the call, and for each of the three tries of the library to get an access token. The library has no limit of its own, and all later requests wait for the one that hangs.
const timeLimitMs = 5000;
const tokenTimeLimitMs = 2000;

const answerSchema = z.object({ tokenPayloadExternal: z.looseObject({}) });

// Only Google can read a token of the app (https://developer.android.com/google/play/integrity/standard).
export function createGoogleDecoder({
  client_email: email,
  private_key: key,
}: ServiceAccount): DecodeToken {
  const client = new JWT({
    email,
    key,
    scopes: [scope],
    transporterOptions: { timeout: tokenTimeLimitMs },
  });

  return async (integrityToken) => {
    const { token } = await client.getAccessToken();
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        authorization: `Bearer ${String(token)}`,
        'content-type': 'application/json',
      },
      body: JSON.stringify({ integrityToken }),
      signal: AbortSignal.timeout(timeLimitMs),
    });
    // Google answers 400 for a token it did not make.
    if (response.status === 400) {
      return null;
    }
    if (!response.ok) {
      throw new Error(`Play Integrity answered ${response.status}`);
    }
    return answerSchema.parse(await response.json()).tokenPayloadExternal;
  };
}
