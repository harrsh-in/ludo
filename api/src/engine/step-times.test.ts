import { expect, it } from 'vitest';

import { engineCases } from '../test/engine-cases';
import { stepTimes } from './step-times';

it('has the step times of the app', () => {
  expect(stepTimes).toEqual(engineCases.stepTimes);
});
