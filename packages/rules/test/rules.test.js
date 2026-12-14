import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { checkFixture, checkFixtureDir, fixturesDir, rules } from '../src/check.js';

const example = JSON.parse(readFileSync(new URL('./examples/GR1-six-enters.json', import.meta.url), 'utf8'));
const acceptance = readFileSync(new URL('../../../docs/testing/acceptance.md', import.meta.url), 'utf8');
const rulesDoc = readFileSync(new URL('../../../docs/product/rules.md', import.meta.url), 'utf8');
const clone = () => structuredClone(example);
const fixtureFiles = () => checkFixtureDir(fixturesDir).files.map(file => JSON.parse(readFileSync(fileURLToPath(new URL(`../fixtures/${file}`, import.meta.url)), 'utf8')));

test('board geometry is consistent', () => {
  const b = rules.board;
  assert.equal(b.colours.length, 4);
  assert.deepEqual(b.startSquares, [0, 1, 2, 3].map(i => i * (b.trackLength / 4)));
  assert.deepEqual(b.starSquares, b.startSquares.map(s => s + 8));
  assert.equal(b.lastTrackStep, b.trackLength - 2);
  assert.equal(b.home, b.lastTrackStep + b.homeColumnLength + 1);
  assert.equal(b.yard, -1);
});

test('every fixture in fixtures/ is valid for the current rules version', () => {
  const { problems } = checkFixtureDir(fixturesDir);
  assert.deepEqual(problems, []);
});

test('every fixture names acceptance cases that exist', () => {
  const ids = new Set([...acceptance.matchAll(/^\| ([A-Z]{1,2}\d+) \|/gm)].map(m => m[1]));
  for (const fixture of fixtureFiles()) {
    for (const t of fixture.tests) assert.ok(ids.has(t), `${fixture.id} names unknown test ${t}`);
  }
  assert.ok(example.tests.every(t => ids.has(t)));
});

test('fixtures name only existing rules and cover every play rule', () => {
  const ruleIds = [...rulesDoc.matchAll(/^\| ([RQ]\d+) \|/gm)].map(m => m[1]);
  const named = new Set(fixtureFiles().flatMap(f => f.rules));
  for (const r of named) assert.ok(ruleIds.includes(r), `fixtures name unknown rule ${r}`);
  const uncovered = ruleIds.filter(r => r.startsWith('R') && !named.has(r));
  assert.deepEqual(uncovered, []);
});

test('the example fixture is valid', () => {
  assert.deepEqual(checkFixture(example, 'GR1-six-enters.json'), []);
});

test('a fixture for another rules version is rejected', () => {
  const f = clone();
  f.rulesVersion = rules.rulesVersion + 1;
  assert.match(checkFixture(f, 'GR1-six-enters.json').join(), /rulesVersion/);
});

test('an id that differs from the file name is rejected', () => {
  assert.match(checkFixture(clone(), 'other.json').join(), /file name/);
});

test('legal actions out of canonical order are rejected', () => {
  const f = clone();
  f.steps[0].expect.legal.reverse();
  assert.match(checkFixture(f, 'GR1-six-enters.json').join(), /canonical order/);
});

test('schema rejects floats, unknown fields and bad positions', () => {
  const cases = [
    f => { f.steps[0].command.die = 6.5; },
    f => { f.state.seed = 1; },
    f => { f.state.seats[0].tokens[0] = 57; },
    f => { f.state.seats[0].status = 'quit'; },
    f => { f.steps[2].expect.reject = 'nope'; },
  ];
  for (const mutate of cases) {
    const f = clone();
    mutate(f);
    assert.notDeepEqual(checkFixture(f, 'GR1-six-enters.json'), [], mutate.toString());
  }
});
