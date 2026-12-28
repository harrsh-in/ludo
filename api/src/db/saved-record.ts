// The record a write gives back with `returning`.
export function savedRecord<Saved>([record]: Saved[]): Saved {
  if (record === undefined) {
    throw new Error('nothing was saved');
  }
  return record;
}
