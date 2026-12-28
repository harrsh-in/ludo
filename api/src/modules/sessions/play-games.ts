import { z } from 'zod';

import { AppError } from '../../lib/errors';

// The OAuth client of the game server in Play Games Services.
export interface PlayGamesClient {
  clientId: string;
  clientSecret: string;
}

const tokenUrl = 'https://oauth2.googleapis.com/token';
const playerUrl = 'https://games.googleapis.com/games/v1/players/me';
// For both calls together, below the time limit of the app.
const timeLimitMs = 5000;

const tokenAnswer = z.object({
  access_token: z.string().optional(),
  error: z.string().optional(),
});
const playerAnswer = z.object({ playerId: z.string().min(1) });

export const playGamesRefused = () =>
  new AppError('PLAY_GAMES_REFUSED', 'Play Games could not sign you in', 401);

// The Play Games player behind a one time code of the app (https://developer.android.com/games/pgs/android/server-access).
export async function readPlayGamesId(
  { clientId, clientSecret }: PlayGamesClient,
  authCode: string,
): Promise<string> {
  const signal = AbortSignal.timeout(timeLimitMs);
  const exchanged = await fetch(tokenUrl, {
    method: 'POST',
    body: new URLSearchParams({
      client_id: clientId,
      client_secret: clientSecret,
      code: authCode,
      grant_type: 'authorization_code',
      // Empty, as in Google's sample: the code never went through a web page.
      redirect_uri: '',
    }),
    signal,
  });
  const { access_token: accessToken, error } = tokenAnswer.parse(
    await exchanged.json(),
  );
  // A code that is wrong, too old or used.
  if (error === 'invalid_grant') {
    throw playGamesRefused();
  }
  if (accessToken === undefined) {
    throw new Error(`Google gave no token: ${exchanged.status} ${error}`);
  }
  const player = await fetch(playerUrl, {
    headers: { authorization: `Bearer ${accessToken}` },
    signal,
  });
  return playerAnswer.parse(await player.json()).playerId;
}
