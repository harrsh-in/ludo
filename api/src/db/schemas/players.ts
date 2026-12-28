import { pgTable, text, uuid } from 'drizzle-orm/pg-core';

import { moment } from './moment';

export const players = pgTable('players', {
  id: uuid().primaryKey().defaultRandom(),
  name: text().notNull(),
  // Null for a guest.
  googleSubject: text().unique('players_google_subject_unique'),
  createdAt: moment().notNull().defaultNow(),
});
