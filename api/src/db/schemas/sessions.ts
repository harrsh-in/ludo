import { index, pgTable, text, uuid } from 'drizzle-orm/pg-core';

import { moment } from './moment';
import { players } from './players';

export const sessions = pgTable(
  'sessions',
  {
    // Only the hash of a token is kept.
    tokenHash: text().primaryKey(),
    playerId: uuid()
      .notNull()
      .references(() => players.id, { onDelete: 'cascade' }),
    createdAt: moment().notNull().defaultNow(),
    lastUsedAt: moment().notNull().defaultNow(),
  },
  (table) => [index('sessions_player_id_index').on(table.playerId)],
);
