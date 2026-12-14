import { readdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { botChoices, chooseBotToken } from '../src/rules/bot.js';
import { apply, RULES_VERSION, type GameState } from '../src/rules/engine.js';

// G3: bots choose from the current die and public board only. Shared bot fixtures replay recorded dice.
const botsDir = fileURLToPath(new URL('../../../packages/rules/bots/', import.meta.url));

interface BotFixture {
  rulesVersion: number;
  id: string;
  state: GameState;
  steps: { die: number; best: number[]; good: number[] }[];
}

const fixtures = readdirSync(botsDir)
  .filter((name) => name.endsWith('.json'))
  .map((name) => JSON.parse(readFileSync(`${botsDir}${name}`, 'utf8')) as BotFixture);

function rolled(state: GameState, die: number): GameState {
  const result = apply(state, { type: 'roll', seat: state.turn, die });
  if (!result.ok) throw new Error(`roll rejected: ${result.reject}`);
  return result.state;
}

describe('bot fixtures', () => {
  it('finds fixtures', () => {
    expect(fixtures.length).toBeGreaterThan(0);
  });

  describe.each(fixtures.map((fixture) => [fixture.id, fixture] as const))('%s', (_, fixture) => {
    it('replays the recorded dice', () => {
      expect(fixture.rulesVersion).toBe(RULES_VERSION);
      let state = fixture.state;
      fixture.steps.forEach((step, index) => {
        state = rolled(state, step.die);
        const label = `step ${index + 1}: die ${step.die}`;
        expect(botChoices(state), label).toEqual({ best: step.best, good: step.good });
        const token = step.best[0];
        if (token === undefined) return;
        const moved = apply(state, { type: 'move', seat: state.turn, token });
        expect(moved.ok, label).toBe(true);
        if (moved.ok) state = moved.state;
      });
    });
  });
});

describe('chooseBotToken', () => {
  const threatened = fixtures.find((fixture) => fixture.id === 'G3-recorded-dice')!;
  const state = rolled(threatened.state, 6);

  it('usually plays a best move', () => {
    expect(chooseBotToken(state, () => 0.5)).toBe(0);
  });

  it('sometimes plays another reasonable move', () => {
    const draws = [0.1, 0.99];
    expect(chooseBotToken(state, () => draws.shift()!)).toBe(3);
  });

  it('picks at random between equally good moves', () => {
    const tied = rolled(fixtures.find((fixture) => fixture.id === 'G3-furthest-token')!.state, 2);
    expect(chooseBotToken(tied, () => 0.5)).toBe(1);
    expect(chooseBotToken(tied, () => 0.2)).toBe(0);
  });

  it('returns null outside a move phase', () => {
    expect(chooseBotToken(threatened.state)).toBeNull();
  });
});
