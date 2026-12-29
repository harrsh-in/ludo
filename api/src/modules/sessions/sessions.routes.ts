import type { Database } from '../../db';
import type { LiveMatches } from '../matches/live-matches';
import type { PlayGamesClient } from './play-games';
import type { FastifyPluginCallback } from 'fastify';

import { z } from 'zod';

import { parseInput } from '../../lib/parse-input';
import { provenLimit } from '../../plugins/integrity';
import { requestSession } from '../../plugins/session';
import { playerName } from '../players/player';
import { playGamesRefused, readPlayGamesId } from './play-games';
import { signInWithPlayGames } from './sign-in';

const playGamesBody = z.object({
  authCode: z.string().min(1).max(2048),
  name: playerName,
});

// Open to anyone, as a new phone has no token. A guest sends theirs, to keep the profile.
export const playGamesRoutes: FastifyPluginCallback<{
  database: Database;
  liveMatches: LiveMatches;
  playGames: PlayGamesClient | undefined;
}> = (fastify, { database, liveMatches, playGames }, done) => {
  fastify.post('/sessions/play-games', provenLimit, async (request) => {
    const session = await requestSession(database, request);
    const { authCode, name } = parseInput(playGamesBody, request.body);
    if (!playGames) {
      throw playGamesRefused();
    }
    const playGamesId = await readPlayGamesId(playGames, authCode);
    return signInWithPlayGames(database, liveMatches, {
      name,
      playGamesId,
      session,
    });
  });
  done();
};
