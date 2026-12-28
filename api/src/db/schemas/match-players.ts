import { sql } from 'drizzle-orm';
import {
  index,
  pgEnum,
  pgTable,
  primaryKey,
  uniqueIndex,
  uuid,
} from 'drizzle-orm/pg-core';

import { seatColors } from '../../engine/board';
import { matches } from './matches';
import { moment } from './moment';
import { players } from './players';

export const seatColor = pgEnum('seat_color', seatColors);

// The people of a match.
export const matchPlayers = pgTable(
  'match_players',
  {
    matchId: uuid()
      .notNull()
      .references(() => matches.id, { onDelete: 'cascade' }),
    playerId: uuid()
      .notNull()
      .references(() => players.id, { onDelete: 'cascade' }),
    // Null until picked.
    color: seatColor(),
    joinedAt: moment().notNull().defaultNow(),
    // Set when the host removed the person, who then cannot join again.
    removedAt: moment(),
  },
  (table) => [
    primaryKey({ columns: [table.matchId, table.playerId] }),
    uniqueIndex('match_players_color_index')
      .on(table.matchId, table.color)
      .where(sql`${table.removedAt} is null`),
    index('match_players_player_id_index').on(table.playerId),
  ],
);
