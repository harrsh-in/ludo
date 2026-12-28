import { pickOne } from './secure-random';

// The names of mobile/lib/features/new_game/bot_names.dart. Every made-up name is one of these (user choice).
export const botNames = ['Kabir', 'Rohan', 'Kiara', 'Navya'] as const;

// A random one that no seat of [taken] has, so no bot shares a name with a person.
export const freeBotName = (taken: readonly string[]) =>
  pickOne(botNames.filter((name) => !taken.includes(name)));
