// The turn state machine of mobile/lib/features/game/game_provider.dart, with no timers: `waitMs` says how long a step lasts.
import type { SeatColor } from './board';
import type { Match } from './ludo-match';

import { yardSteps } from './board';
import {
  activeSeat,
  giveSeatToBot,
  isOver,
  legalMoves,
  moveToken,
  outcomeOf,
  passTurn,
  rollDie,
} from './ludo-match';
import { delay, pickOne, rollDie as randomDie } from './secure-random';
import { stepTimes } from './step-times';

// The names of mobile/lib/features/game/turn_phase.dart.
export type TurnPhase =
  | 'checkingMoves'
  | 'gameOver'
  | 'moving'
  | 'rolling'
  | 'waitingForRoll'
  | 'waitingForToken';

export interface Turn {
  // The result of the roll or move under way, decided and saved before it is shown.
  after: Match | null;
  die: number | null;
  // The person ran out of time: a bot plays until the turn passes to another seat.
  isBotPlaying: boolean;
  // The match as shown.
  match: Match;
  phase: TurnPhase;
  // The token that is moving.
  token: number | null;
  // How long this step lasts. Null while it waits for a tap.
  waitMs: number | null;
}

const isBot = ({ isBotPlaying, match }: Pick<Turn, 'isBotPlaying' | 'match'>) =>
  isBotPlaying || activeSeat(match).type === 'BOT';

function awaitRoll(
  match: Match,
  die: number | null,
  isBotPlaying: boolean,
): Turn {
  const turn = { after: null, die, isBotPlaying, match, token: null };
  if (isOver(match)) {
    return { ...turn, phase: 'gameOver', waitMs: null };
  }
  return {
    ...turn,
    phase: 'waitingForRoll',
    waitMs: isBot(turn)
      ? delay(stepTimes.botRollWait)
      : stepTimes.personRollWait,
  };
}

// [match] holds a roll. A roll that moves nothing is only shown, and a single move needs no tap.
function chooseMove(match: Match, isBotPlaying: boolean): Turn {
  const turn = {
    after: null,
    die: match.lastDieValue,
    isBotPlaying,
    match,
    token: null,
  };
  const outcome = outcomeOf(match);
  if (outcome !== 'canMove') {
    return {
      ...turn,
      phase: 'checkingMoves',
      waitMs:
        outcome === 'threeSixes'
          ? stepTimes.threeSixesPause
          : stepTimes.noMovesPause,
    };
  }
  const botWaitMs = isBot(turn) ? delay(stepTimes.botMoveWait) : null;
  return legalMoves(match).size === 1
    ? {
        ...turn,
        phase: 'checkingMoves',
        waitMs: botWaitMs ?? stepTimes.autoMovePause,
      }
    : { ...turn, phase: 'waitingForToken', waitMs: botWaitMs };
}

// A bot takes over a seat. In that seat's own turn the step starts again as a bot's, and a roll or move under way stays.
export function giveTurnSeatToBot(
  turn: Turn,
  color: SeatColor,
  botName: string,
): Turn {
  const { after, die, match, phase } = turn;
  const taken = {
    ...turn,
    after: after && giveSeatToBot(after, color, botName),
    match: giveSeatToBot(match, color, botName),
  };
  if (activeSeat(match).color !== color) {
    return taken;
  }
  if (phase === 'waitingForRoll') {
    return awaitRoll(taken.match, die, false);
  }
  return phase === 'checkingMoves' || phase === 'waitingForToken'
    ? chooseMove(taken.match, false)
    : taken;
}

// Where a match stands as it is loaded. A saved roll is played, not rolled again.
export const resumeTurn = (match: Match): Turn =>
  match.lastDieValue === null
    ? awaitRoll(match, null, false)
    : chooseMove(match, false);

export function startRoll(turn: Turn, throwDie = randomDie): Turn {
  const die = throwDie();
  return {
    ...turn,
    after: rollDie(turn.match, die),
    die,
    phase: 'rolling',
    waitMs: delay(stepTimes.rollTime),
  };
}

export function startMove(turn: Turn, token: number): Turn {
  const { match } = turn;
  const after = moveToken(match, token);
  const [from = 0, to = 0] = [match, after].map(
    ({ seats }) => seats[match.activeSeatIndex]?.tokens[token],
  );
  // Leaving the yard is one step.
  const squares = from === yardSteps ? 1 : to - from;
  return {
    ...turn,
    after,
    phase: 'moving',
    token,
    waitMs: stepTimes.stepDuration * squares,
  };
}

// What follows the current step once its time is up.
export function nextTurn(turn: Turn, throwDie = randomDie): Turn {
  const { after, die, isBotPlaying, match, phase } = turn;
  const latest = after ?? match;
  const endStep = (reached: Match) =>
    awaitRoll(
      reached,
      die,
      isBotPlaying && reached.activeSeatIndex === match.activeSeatIndex,
    );
  switch (phase) {
    case 'waitingForRoll': {
      // A person's die takes a tap once the word on screen has had its time.
      return isBot(turn)
        ? startRoll(turn, throwDie)
        : { ...turn, waitMs: null };
    }
    case 'rolling': {
      return chooseMove(latest, isBotPlaying);
    }
    // Only a bot waits with a timer at the choice of a token.
    case 'checkingMoves':
    case 'waitingForToken': {
      return outcomeOf(match) === 'canMove'
        ? startMove(turn, pickOne(legalMoves(match).keys()))
        : endStep(passTurn(match));
    }
    case 'gameOver':
    case 'moving': {
      return endStep(latest);
    }
  }
}
