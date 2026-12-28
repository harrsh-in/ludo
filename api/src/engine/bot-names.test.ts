import { expect, it } from 'vitest';

import { freeBotName } from './bot-names';

it('gives no bot the name of a person, in any case', () => {
  expect(freeBotName(['kabir', 'ROHAN', 'Kiara'])).toBe('Navya');
});
