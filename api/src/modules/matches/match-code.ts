import type { Database } from '../../db';

import { randomInt } from 'node:crypto';

import { eq } from 'drizzle-orm';

import { matches } from '../../db/schemas';

// Six digits, as text, as it can start with 0.
export const drawCode = () =>
  randomInt(0, 1_000_000).toString().padStart(6, '0');

// A code no match has now.
export async function freeCode(database: Database): Promise<string> {
  const code = drawCode();
  const [taken] = await database
    .select({ id: matches.id })
    .from(matches)
    .where(eq(matches.code, code));
  return taken ? freeCode(database) : code;
}
