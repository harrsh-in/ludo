import type { z } from 'zod';

import { AppError } from './errors';

export function parseInput<Schema extends z.ZodType>(
  schema: Schema,
  input: unknown,
): z.output<Schema> {
  const parsed = schema.safeParse(input);
  if (!parsed.success) {
    throw new AppError('VALIDATION_ERROR', 'The request is not valid', 400);
  }
  return parsed.data;
}
