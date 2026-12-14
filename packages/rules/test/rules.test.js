import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { botsDir, checkBotFixture, checkFixture, checkFixtureDir, fixturesDir, rules } from '../src/check.js';

const example = JSON.parse(readFileSync(new URL('./examples/GR1-six-enters.json', import.meta.url), 'utf8'));
const acceptance = readFileSync(new URL('../../../docs/testing/acceptance.md', import.meta.url), 'utf8');
const rulesDoc = readFileSync(new URL('../../../docs/product/rules.md', import.meta.url), 'utf8');
const clone = () => structuredClone(example);
const readDir = (dir, check) => checkFixtureDir(dir, check).files.map(file => JSON.parse(readFileSync(join(dir, file), 'utf8')));
const fixtureFiles = () => [...readDir(fixturesDir, checkFixture), ...readDir(botsDir, checkBotFixture)];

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

test('every fixture in bots/ is valid for the current rules version', () => {
  const { files, problems } = checkFixtureDir(botsDir, checkBotFixture);
  assert.ok(files.length > 0);
  assert.deepEqual(problems, []);
});

test('fixture ids are unique across fixtures/ and bots/', () => {
  const ids = fixtureFiles().map(f => f.id);
  assert.equal(new Set(ids).size, ids.length);
});

test('every fixture names acceptance cases that exist', () => {
  const ids = new Set([...acceptance.matchAll(/^\| ([A-Z]{1,2}\d+) \|/gm)].map(m => m[1]));
  for (const fixture of fixtureFiles()) {
    for (const t of fixture.tests) assert.ok(ids.has(t), `${fixture.id} names unknown test ${t}`);
  }
  assert.ok(example.tests.every(t => ids.has(t)));
});

test('fixtures name only existing rules and cover every rule', () => {
  const ruleIds = [...rulesDoc.matchAll(/^\| ([RQB]\d+) \|/gm)].map(m => m[1]);
  const named = new Set(fixtureFiles().flatMap(f => f.rules));
  for (const r of named) assert.ok(ruleIds.includes(r), `fixtures name unknown rule ${r}`);
  const uncovered = ruleIds.filter(r => !named.has(r));
  assert.deepEqual(uncovered, []);
});

test('the example fixture is valid', () => {
  assert.deepEqual(checkFixture(example, 'GR1-six-enters.json'), []);
});

test('bot token sets out of order, outside good or half empty are rejected', () => {
  const bot = { rulesVersion: rules.rulesVersion, id: 'G3-x', rules: ['B1'], tests: ['G3'], description: 'x', state: example.state, steps: [{ die: 1, best: [0], good: [0] }] };
  assert.deepEqual(checkBotFixture(bot, 'G3-x.json'), []);
  const cases = [
    { die: 1, best: [1, 0], good: [0, 1] },
    { die: 1, best: [2], good: [0] },
    { die: 1, best: [], good: [0] },
    { die: 7, best: [0], good: [0] },
  ];
  for (const step of cases) {
    assert.notDeepEqual(checkBotFixture({ ...bot, steps: [step] }, 'G3-x.json'), [], JSON.stringify(step));
  }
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
