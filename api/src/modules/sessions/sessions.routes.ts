import type { Database } from '../../db';
import type { LiveMatches } from '../matches/live-matches';
import type { PlayGamesClient } from './play-games';
import type { FastifyPluginCallback } from 'fastify';

import { z } from 'zod';

import { parseInput } from '../../lib/parse-input';
import { strictLimit } from '../../lib/per-minute';
import { requestSession } from '../../plugins/session';
import { playerName } from '../players/player';
import { playGamesRefused, readPlayGamesId } from './play-games';
import { endSession } from './sessions.service';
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
  fastify.post('/sessions/play-games', strictLimit, async (request) => {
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

export const sessionsRoutes: FastifyPluginCallback<{
  database: Database;
  liveMatches: LiveMatches;
}> = (fastify, { database, liveMatches }, done) => {
  fastify.delete('/current', async (request, reply) => {
    const { tokenHash } = request.session;
    await endSession(database, tokenHash);
    await liveMatches.signOut(tokenHash);
    return reply.code(204).send();
  });
  done();
};
