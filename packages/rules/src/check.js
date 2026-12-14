// Validates rule and bot fixtures: JSON schema, rules version, file name, unique IDs, canonical legal-action order and bot token sets.
import { readFileSync, readdirSync } from 'node:fs';
import { basename, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import Ajv from 'ajv/dist/2020.js';

const root = fileURLToPath(new URL('..', import.meta.url));

export const rules = JSON.parse(readFileSync(join(root, 'rules.json'), 'utf8'));
const schema = JSON.parse(readFileSync(join(root, 'schema/fixture.schema.json'), 'utf8'));
const botSchema = JSON.parse(readFileSync(join(root, 'schema/bot.schema.json'), 'utf8'));
const ajv = new Ajv({ allErrors: true, strict: true, strictTypes: false }).addSchema(schema);
const validate = ajv.getSchema(schema.$id);
const validateBot = ajv.compile(botSchema);

// Schema problems for one fixture, or an empty list when it matches.
function schemaProblems(fixture, fileName, schemaValidate) {
  if (schemaValidate(fixture)) return [];
  return schemaValidate.errors.map(e => `${fileName}: ${e.instancePath || '/'} ${e.message}`);
}

// Problems shared by both fixture kinds once the schema matches: rules version and file name.
function checkCommon(fixture, fileName) {
  const problems = [];
  if (fixture.rulesVersion !== rules.rulesVersion) {
    problems.push(`${fileName}: rulesVersion ${fixture.rulesVersion} does not match ${rules.rulesVersion}`);
  }
  if (basename(fileName, '.json') !== fixture.id) {
    problems.push(`${fileName}: id ${fixture.id} does not match the file name`);
  }
  return problems;
}

// Returns a list of problems for one parsed rule fixture. An empty list means the fixture is valid.
export function checkFixture(fixture, fileName) {
  const invalid = schemaProblems(fixture, fileName, validate);
  if (invalid.length) return invalid;
  const problems = checkCommon(fixture, fileName);
  fixture.steps.forEach((step, i) => {
    const legal = step.expect.legal;
    if (legal && JSON.stringify(legal) !== JSON.stringify(canonical(legal))) {
      problems.push(`${fileName}: step ${i} legal actions are not in canonical order`);
    }
  });
  return problems;
}

// Returns a list of problems for one parsed bot fixture: best and good ascending, best inside good, both empty together.
export function checkBotFixture(fixture, fileName) {
  const invalid = schemaProblems(fixture, fileName, validateBot);
  if (invalid.length) return invalid;
  const problems = checkCommon(fixture, fileName);
  const ascending = list => list.every((t, i) => i === 0 || list[i - 1] < t);
  fixture.steps.forEach((step, i) => {
    if (!ascending(step.best) || !ascending(step.good)) problems.push(`${fileName}: step ${i} token sets are not ascending`);
    if (!step.best.every(t => step.good.includes(t))) problems.push(`${fileName}: step ${i} best is not inside good`);
    if ((step.best.length === 0) !== (step.good.length === 0)) problems.push(`${fileName}: step ${i} best and good must be empty together`);
  });
  return problems;
}

// Canonical order: by seat, then roll before move, then by token.
export function canonical(actions) {
  const rank = a => [a.seat, a.type === 'roll' ? 0 : 1, a.token ?? -1];
  return [...actions].sort((a, b) => {
    const [x, y] = [rank(a), rank(b)];
    return x[0] - y[0] || x[1] - y[1] || x[2] - y[2];
  });
}

// Checks every *.json fixture in a directory, including duplicate IDs across files.
export function checkFixtureDir(dir, check = checkFixture) {
  const files = readdirSync(dir).filter(f => f.endsWith('.json')).sort();
  const problems = [];
  const seen = new Set();
  for (const file of files) {
    let fixture;
    try {
      fixture = JSON.parse(readFileSync(join(dir, file), 'utf8'));
    } catch (err) {
      problems.push(`${file}: ${err.message}`);
      continue;
    }
    problems.push(...check(fixture, file));
    if (seen.has(fixture.id)) problems.push(`${file}: duplicate id ${fixture.id}`);
    seen.add(fixture.id);
  }
  return { files, problems };
}

export const fixturesDir = join(root, 'fixtures');
export const botsDir = join(root, 'bots');
