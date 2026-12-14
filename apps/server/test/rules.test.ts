import { readdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { apply, BOARD, legalActions, RULES_VERSION, type Action, type Command, type GameState, type RejectReason } from '../src/rules/engine.js';

// G4: the shared fixtures in packages/rules are the contract both engines must pass.
const rulesDir = fileURLToPath(new URL('../../../packages/rules/', import.meta.url));

interface Fixture {
  rulesVersion: number;
  id: string;
  state: GameState;
  steps: { command: Command; expect: { state: GameState; legal: Action[] } | { reject: RejectReason } }[];
}

function readJson<T>(path: string): T {
  return JSON.parse(readFileSync(path, 'utf8')) as T;
}

const rules = readJson<{ rulesVersion: number; board: Record<string, unknown> }>(`${rulesDir}rules.json`);

const fixturePaths = [
  ...readdirSync(`${rulesDir}fixtures`).map((name) => `${rulesDir}fixtures/${name}`),
  `${rulesDir}test/examples/GR1-six-enters.json`,
].filter((path) => path.endsWith('.json'));

describe('rules engine', () => {
  it('matches the rules version and board geometry', () => {
    expect(RULES_VERSION).toBe(rules.rulesVersion);
    const { colours, ...geometry } = rules.board;
    expect(BOARD.seats).toBe((colours as string[]).length);
    expect({ ...BOARD, seats: undefined }).toEqual({ ...geometry, seats: undefined });
  });

  it('finds fixtures', () => {
    expect(fixturePaths.length).toBeGreaterThan(1);
  });

  describe.each(fixturePaths.map((path) => [path.slice(rulesDir.length), readJson<Fixture>(path)] as const))('%s', (_, fixture) => {
    it('uses the engine rules version', () => {
      expect(fixture.rulesVersion).toBe(RULES_VERSION);
    });

    it('passes every step', () => {
      let state = fixture.state;
      fixture.steps.forEach((step, index) => {
        const before = structuredClone(state);
        const result = apply(state, step.command);
        const label = `step ${index + 1}: ${JSON.stringify(step.command)}`;
        expect(state, `${label} mutated its input`).toEqual(before);
        if ('reject' in step.expect) {
          expect(result, label).toEqual({ ok: false, reject: step.expect.reject });
          return;
        }
        expect(result.ok, label).toBe(true);
        if (!result.ok) return;
        expect(result.state, label).toEqual(step.expect.state);
        expect(legalActions(result.state), label).toEqual(step.expect.legal);
        state = result.state;
      });
    });
  });
});
