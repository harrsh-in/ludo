import type { Match } from '../../engine/ludo-match';

import {
  integer,
  jsonb,
  pgEnum,
  pgTable,
  text,
  uuid,
} from 'drizzle-orm/pg-core';

import { moment } from './moment';
import { players } from './players';

export const matchStatus = pgEnum('match_status', [
  'lobby',
  'playing',
  'finished',
]);

export const matches = pgTable('matches', {
  id: uuid().primaryKey().defaultRandom(),
  // The 6 digits that let people in. Null once started.
  code: text().unique(),
  status: matchStatus().notNull().default('lobby'),
  // Always one of the people of the match.
  hostId: uuid()
    .notNull()
    .references(() => players.id),
  // The saved form of docs/LUDO_RULES.md section 9. Null in the lobby.
  state: jsonb().$type<Match>(),
  // Goes up by 1 at every save.
  version: integer().notNull().default(0),
  lastActiveAt: moment().notNull().defaultNow(),
});
