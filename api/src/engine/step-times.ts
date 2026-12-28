// The step lengths of mobile/lib/core/layout.dart, in milliseconds. docs/engine-cases.json checks that they are the same. A range is drawn from anew each time.
export const stepTimes = {
  autoMovePause: 350,
  botMoveWait: [350, 900],
  botRollWait: [800, 1200],
  noMovesPause: 1200,
  personRollWait: 500,
  rollTime: [700, 900],
  stepDuration: 150,
  threeSixesPause: 1500,
} as const;
