// Validates rule fixtures: JSON schema, rules version, file name, unique IDs and canonical legal-action order.
import { readFileSync, readdirSync } from 'node:fs';
import { basename, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import Ajv from 'ajv/dist/2020.js';

const root = fileURLToPath(new URL('..', import.meta.url));

export const rules = JSON.parse(readFileSync(join(root, 'rules.json'), 'utf8'));
const schema = JSON.parse(readFileSync(join(root, 'schema/fixture.schema.json'), 'utf8'));
const validate = new Ajv({ allErrors: true, strict: true, strictTypes: false }).compile(schema);

// Returns a list of problems for one parsed fixture. An empty list means the fixture is valid.
export function checkFixture(fixture, fileName) {
  if (!validate(fixture)) {
    return validate.errors.map(e => `${fileName}: ${e.instancePath || '/'} ${e.message}`);
  }
  const problems = [];
  if (fixture.rulesVersion !== rules.rulesVersion) {
    problems.push(`${fileName}: rulesVersion ${fixture.rulesVersion} does not match ${rules.rulesVersion}`);
  }
  if (basename(fileName, '.json') !== fixture.id) {
    problems.push(`${fileName}: id ${fixture.id} does not match the file name`);
  }
  fixture.steps.forEach((step, i) => {
    const legal = step.expect.legal;
    if (legal && JSON.stringify(legal) !== JSON.stringify(canonical(legal))) {
      problems.push(`${fileName}: step ${i} legal actions are not in canonical order`);
    }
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
export function checkFixtureDir(dir) {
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
    problems.push(...checkFixture(fixture, file));
    if (seen.has(fixture.id)) problems.push(`${file}: duplicate id ${fixture.id}`);
    seen.add(fixture.id);
  }
  return { files, problems };
}

export const fixturesDir = join(root, 'fixtures');
