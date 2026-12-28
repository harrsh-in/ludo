import { pgTable, text, uuid } from 'drizzle-orm/pg-core';

import { moment } from './moment';

export const players = pgTable('players', {
  id: uuid().primaryKey().defaultRandom(),
  name: text().notNull(),
  // Null for a guest.
  playGamesId: text().unique('players_play_games_id_unique'),
  createdAt: moment().notNull().defaultNow(),
});
