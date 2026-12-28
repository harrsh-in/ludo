import { timestamp } from 'drizzle-orm/pg-core';

// A point in time, kept with its time zone.
export const moment = () => timestamp({ withTimezone: true });
