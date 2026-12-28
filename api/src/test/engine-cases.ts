import type { Match, RollOutcome } from '../engine/ludo-match';

import { z } from 'zod';

import casesFile from '../../../docs/engine-cases.json';

interface EngineCases {
  cases: {
    match: Match;
    name: string;
    steps: {
      after?: Match;
      die: number;
      legalMoves: Record<string, number>;
      outcome: RollOutcome;
      token: number | null;
    }[];
  }[];
  stepTimes: unknown;
}

// The cases the app writes from its own rules (mobile/tool/engine_cases_test.dart).
export const engineCases = z.custom<EngineCases>().parse(casesFile);
