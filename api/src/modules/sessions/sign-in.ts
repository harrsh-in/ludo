import type { Database } from '../../db';
import type { LiveMatches } from '../matches/live-matches';
import type { Player } from '../players/player';
import type { Session } from './sessions.service';

import { eq } from 'drizzle-orm';

import { savedRecord } from '../../db/saved-record';
import { players } from '../../db/schemas';
import { inAMatch, openMatchId } from '../matches/open-match';
import { toPlayer } from '../players/player';
import { createPlayer, deletePlayer } from '../players/players.service';
import { createSession } from './sessions.service';

interface PlayGamesSignIn {
  name: string;
  playGamesId: string;
  // Of the phone that signs in, if it has one.
  session: Session | undefined;
}

// Which profile a Play Games player gets, and what becomes of the guest of the phone (docs/ONLINE.md).
export async function signInWithPlayGames(
  database: Database,
  liveMatches: LiveMatches,
  { name, playGamesId, session }: PlayGamesSignIn,
): Promise<{ player: Player; token: string }> {
  const guest =
    session?.player.hasPlayGames === false ? session.player : undefined;
  const [known] = await database
    .select()
    .from(players)
    .where(eq(players.playGamesId, playGamesId));
  if (known) {
    if (guest) {
      if ((await openMatchId(database, guest.id)) !== null) {
        throw inAMatch();
      }
      await deletePlayer(database, liveMatches, guest.id);
    }
    return {
      player: toPlayer(known),
      token: await createSession(database, known.id),
    };
  }
  if (!guest) {
    return createPlayer(database, name, playGamesId);
  }
  const player = toPlayer(
    savedRecord(
      await database
        .update(players)
        .set({ playGamesId })
        .where(eq(players.id, guest.id))
        .returning(),
    ),
  );
  return { player, token: await createSession(database, player.id) };
}
