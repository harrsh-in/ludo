'use strict';
// Offline fixture test for check.cjs. Runs from a separate working directory and a
// temporary copy of the project. Writes only under os.tmpdir() and removes it afterwards.
// Usage: node .claude/hooks/test-check.cjs
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const root = path.resolve(__dirname, '../..');
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'ludo-check-'));
const copy = path.join(tmp, 'project');
const cwd = path.join(tmp, 'elsewhere');
fs.mkdirSync(cwd);
for (const p of ['CLAUDE.md', 'README.md', '.claude/settings.json', '.claude/hooks', '.claude/rules', '.claude/skills', 'docs'])
  fs.cpSync(path.join(root, p), path.join(copy, p), { recursive: true });
const memDir = path.join(copy, '.serena/memories/decisions');
fs.mkdirSync(memDir, { recursive: true });

function run(project, args, input) {
  const r = spawnSync(process.execPath, [path.join(project, '.claude/hooks/check.cjs'), ...args],
    { cwd, input, encoding: 'utf8', timeout: 8000, env: { ...process.env, CLAUDE_PROJECT_DIR: project } });
  last = r.stderr;
  return r.status;
}
let last = '';
const post = f => JSON.stringify({ hook_event_name: 'PostToolUse', tool_name: 'Edit', tool_input: { file_path: f } });
const stop = active => JSON.stringify({ hook_event_name: 'Stop', stop_hook_active: active });
const brief = path.join(copy, 'docs/product/brief.md');
const cases = [
  ['full check passes', () => run(copy, []), 0],
  ['post: edited doc passes', () => run(copy, ['--post'], post(brief)), 0],
  ['post: relative path passes', () => run(copy, ['--post'], post('docs/product/turns.md')), 0],
  ['post: file outside project ignored', () => run(copy, ['--post'], post('/etc/hosts')), 0],
  ['post: missing file_path ignored', () => run(copy, ['--post'], JSON.stringify({ tool_input: {} })), 0],
  ['post: invalid JSON is non-blocking error', () => run(copy, ['--post'], 'not json'), 1],
  ['stop: passes', () => run(copy, ['--stop'], stop(false)), 0],
  ['stop: guard skips when already continuing', () => run(copy, ['--stop'], stop(true)), 0],
  ['post: broken link blocks', () => {
    fs.appendFileSync(brief, '\n[missing](nowhere.md)\n'); return run(copy, ['--post'], post(brief)); }, 2],
  ['stop: broken link blocks', () => run(copy, ['--stop'], stop(false)), 2],
  ['full: unknown test reference fails', () => {
    fs.writeFileSync(brief, fs.readFileSync(path.join(root, 'docs/product/brief.md'), 'utf8').replace('| S1 |', '| S9 |'));
    return run(copy, []); }, 1],
  ['full: board task started before its dependency fails', () => {
    fs.copyFileSync(path.join(root, 'docs/product/brief.md'), brief);
    const b = path.join(copy, 'docs/plan/board.md');
    fs.writeFileSync(b, fs.readFileSync(b, 'utf8').replace(/(\| M1-02 \|.*\| )todo( \|)/, '$1doing$2'));
    return run(copy, []); }, 1],
  ['full: board unknown dependency fails', () => {
    const b = path.join(copy, 'docs/plan/board.md');
    fs.writeFileSync(b, fs.readFileSync(path.join(root, 'docs/plan/board.md'), 'utf8').replace('test runner | M1-01 |', 'test runner | M9-99 |'));
    return run(copy, []); }, 1],
  ['full: board dependency on a later task fails', () => {
    const b = path.join(copy, 'docs/plan/board.md');
    fs.writeFileSync(b, fs.readFileSync(path.join(root, 'docs/plan/board.md'), 'utf8').replace('test runner | M1-01 |', 'test runner | M1-03 |'));
    return run(copy, []); }, 1],
  ['full: bloated memory fails', () => {
    fs.copyFileSync(path.join(root, 'docs/plan/board.md'), path.join(copy, 'docs/plan/board.md'));
    fs.copyFileSync(path.join(root, 'docs/product/brief.md'), brief);
    fs.writeFileSync(path.join(memDir, 'fixture.md'), '- decision\n'.repeat(41));
    return run(copy, []); }, 1],
  ['full: memory with history fails', () => {
    fs.writeFileSync(path.join(memDir, 'fixture.md'), '- Database: PostgreSQL. Previously SQLite.\n');
    return run(copy, []); }, 1],
  ['full: auto memory enabled fails', () => {
    fs.rmSync(path.join(memDir, 'fixture.md'));
    const f = path.join(copy, '.claude/settings.json');
    const s = JSON.parse(fs.readFileSync(f, 'utf8'));
    delete s.autoMemoryEnabled;
    fs.writeFileSync(f, JSON.stringify(s));
    return run(copy, []); }, 1],
  ['full: wildcard permission fails', () => {
    fs.copyFileSync(path.join(root, '.claude/settings.json'), path.join(copy, '.claude/settings.json'));
    const f = path.join(copy, '.claude/settings.json');
    const s = JSON.parse(fs.readFileSync(f, 'utf8'));
    s.permissions = { allow: ['Bash(*)'] };
    fs.writeFileSync(f, JSON.stringify(s));
    return run(copy, []); }, 1],
];
let failed = 0;
try {
  for (const [name, fn, want] of cases) {
    const got = fn();
    if (got !== want) failed++;
    const why = got ? ': ' + last.trim().split('\n').slice(1).join('; ') : '';
    console.log((got === want ? 'ok   ' : 'FAIL ') + name + ' (exit ' + got + ', want ' + want + ')' + why);
  }
} finally { fs.rmSync(tmp, { recursive: true, force: true }); }
console.log(failed ? failed + ' fixture case(s) failed.' : 'All ' + cases.length + ' fixture cases passed.');
process.exit(failed ? 1 : 0);
