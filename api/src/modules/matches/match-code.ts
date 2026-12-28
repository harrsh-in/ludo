import type { Database } from '../../db';

import { randomInt } from 'node:crypto';

import { eq } from 'drizzle-orm';

import { matches } from '../../db/schemas';

// Digits as text, as a code can start with 0.
export const codeLength = 6;

export const drawCode = () =>
  randomInt(0, 10 ** codeLength)
    .toString()
    .padStart(codeLength, '0');

// A code no match has now.
export async function freeCode(database: Database): Promise<string> {
  const code = drawCode();
  const [taken] = await database
    .select({ id: matches.id })
    .from(matches)
    .where(eq(matches.code, code));
  return taken ? freeCode(database) : code;
}
