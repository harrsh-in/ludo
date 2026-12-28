import type { players } from '../../db/schemas';

import { z } from 'zod';

// What a person may know of their own profile.
export interface Player {
  hasPlayGames: boolean;
  id: string;
  name: string;
}

export const toPlayer = ({
  playGamesId,
  id,
  name,
}: typeof players.$inferSelect): Player => ({
  hasPlayGames: playGamesId !== null,
  id,
  name,
});

// The longest name, `playerNameMaxLength` of the app. Both count what a person sees as one letter, so names in Indian scripts fit.
const maxNameLength = 14;
const letters = new Intl.Segmenter();

export const playerName = z
  .string()
  .trim()
  .min(1)
  // Far above any real name of 14 letters, so no huge one is saved.
  .max(100)
  .regex(/^\P{Cc}*$/u)
  .refine((name) => [...letters.segment(name)].length <= maxNameLength);
