'use strict';
// Bounded, offline consistency check for the Ludo documentation and Claude setup.
// Usage: node check.cjs            full check, exit 1 on findings
//        node check.cjs --post     PostToolUse hook, reads hook JSON on stdin, exit 2 on findings
//        node check.cjs --stop     Stop hook, reads hook JSON on stdin, exit 2 on findings
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '../..');
const mode = process.argv[2];
const MAX_BYTES = 524288;
const MAX_FILES = 200;

// Files that must exist. Additional docs, rules and skills are discovered below.
const skills = ['turn-audit', 'recovery-review', 'board-review', 'data-review', 'device-budget', 'scope-check'];
const required = ['CLAUDE.md', 'README.md', '.claude/settings.json',
  ...skills.map(s => '.claude/skills/' + s + '/SKILL.md'),
  ...['product', 'tooling'].map(s => '.claude/rules/' + s + '.md'),
  ...['product/brief', 'product/open', 'product/turns', 'design/system', 'database/model',
      'architecture/decisions', 'architecture/recovery', 'testing/acceptance',
      'research/sources', 'research/tooling', 'plan/board'].map(s => 'docs/' + s + '.md')];

function rel(p) { return path.relative(root, p).split(path.sep).join('/'); }
function local(p) {
  const r = path.relative(root, p);
  return r !== '..' && !r.startsWith('..' + path.sep) && !path.isAbsolute(r);
}
function walk(dir, depth, test, out) {
  if (depth < 0 || out.length >= MAX_FILES || !fs.existsSync(dir)) return out;
  for (const e of fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p, depth - 1, test, out);
    else if (e.isFile() && test(p)) out.push(rel(p));
  }
  return out;
}
function discover() {
  const found = [
    ...walk(path.join(root, 'docs'), 3, p => p.endsWith('.md'), []),
    ...walk(path.join(root, '.claude/rules'), 0, p => p.endsWith('.md'), []),
    ...walk(path.join(root, '.claude/skills'), 1, p => path.basename(p) === 'SKILL.md', []),
    ...walk(path.join(root, '.serena/memories'), 2, p => p.endsWith('.md'), [])];
  return [...new Set([...required, ...found])].slice(0, MAX_FILES);
}
function frontmatter(body) { return /^---\r?\n([\s\S]*?)\r?\n---\r?\n/.exec(body)?.[1]; }
function read(name) {
  const p = path.join(root, name);
  if (!local(fs.realpathSync(p))) throw Error('target outside project');
  const stat = fs.statSync(p);
  if (!stat.isFile() || stat.size > MAX_BYTES) throw Error('expected regular file under 512 KiB');
  const body = fs.readFileSync(p, 'utf8');
  if (!body.trim()) throw Error('empty file');
  return body;
}
function checkSettings(body) {
  let s;
  try { s = JSON.parse(body); } catch { throw Error('invalid JSON'); }
  for (const [event, flag] of [['PostToolUse', '--post'], ['Stop', '--stop']]) {
    if (!s?.hooks?.[event]?.some(g => g.hooks?.some(h =>
      h.type === 'command' && h.command?.includes('check.cjs') && h.command.endsWith(flag))))
      throw Error('missing ' + event + ' checker');
  }
  if (s.autoMemoryEnabled !== false) throw Error('autoMemoryEnabled must be false; Serena memories are the project memory');
  const perms = s.permissions || {};
  if (perms.defaultMode === 'bypassPermissions') throw Error('bypassPermissions is not allowed');
  for (const rule of perms.allow || [])
    if (typeof rule !== 'string' || /^\w+$/.test(rule) || rule.includes('(*)') || rule === '*')
      throw Error('wildcard permission ' + JSON.stringify(rule));
  for (const [id, on] of Object.entries(s.enabledPlugins || {}))
    if (!/^[\w.-]+@[\w.-]+$/.test(id) || typeof on !== 'boolean') throw Error('invalid enabledPlugins entry ' + id);
}
// Serena memories hold current business decisions only: small, per domain, no history.
function checkMemory(body) {
  if (Buffer.byteLength(body) > 2048 || body.split('\n').length > 40)
    throw Error('memory over 2 KiB or 40 lines; split by domain or trim');
  const old = /\b(previously|used to|changed from|no longer|superseded|earlier decision)\b/i.exec(body);
  if (old) throw Error('memory records history ("' + old[0] + '"); keep only the current decision');
}
function checkBody(name, body) {
  const p = path.join(root, name);
  if (name.startsWith('.serena/memories/')) return checkMemory(body);
  if (name.endsWith('/SKILL.md')) {
    const meta = frontmatter(body) || '';
    const skill = /^name: (\S+)\s*$/m.exec(meta)?.[1];
    const desc = /^description: (.+)$/m.exec(meta)?.[1];
    if (skill !== path.basename(path.dirname(p)) || !/^[a-z0-9-]{1,64}$/.test(skill) || !desc)
      throw Error('check skill name and description');
    if (desc.length > 1536) throw Error('skill description over 1536 characters');
  }
  if (name.startsWith('.claude/rules/') && !/^paths:\s*$/m.test(frontmatter(body) || ''))
    throw Error('rule needs paths frontmatter');
  for (const m of body.matchAll(/\]\(([^)\s]+)\)/g)) {
    const dest = m[1].split('#')[0];
    if (!dest || /^(https?:|mailto:)/.test(dest)) continue;
    const target = path.resolve(path.dirname(p), dest);
    if (!local(target) || !fs.existsSync(target) || !local(fs.realpathSync(target)))
      throw Error('broken or external local Markdown link ' + dest);
  }
  // Plain repository paths in instructions and skills must exist (root-relative).
  if (/^(CLAUDE\.md|\.claude\/)/.test(name)) {
    for (const m of body.matchAll(/(?<![\w./-])((?:docs|\.claude)\/[\w./-]+\.(?:md|cjs|json))/g))
      if (!fs.existsSync(path.join(root, m[1]))) throw Error('missing referenced path ' + m[1]);
  }
}
function tableIds(body, pattern) {
  return [...body.matchAll(new RegExp('^\\| (' + pattern + ') \\|', 'gm'))].map(m => m[1]);
}
function expand(cell) {
  const ids = [];
  for (const m of cell.matchAll(/\b([A-Z]{1,2})(\d+)(?:[–-]\1?(\d+))?\b/g)) {
    const end = m[3] ? Number(m[3]) : Number(m[2]);
    for (let i = Number(m[2]); i <= end && i - Number(m[2]) < 50; i++) ids.push(m[1] + i);
  }
  return ids;
}
function checkCrossRefs() {
  const brief = read('docs/product/brief.md');
  const tests = tableIds(read('docs/testing/acceptance.md'), '[A-Z]{1,2}\\d+');
  const decisions = tableIds(read('docs/architecture/decisions.md'), 'D\\d+');
  const dup = a => a.filter((x, i) => a.indexOf(x) !== i);
  if (dup(tests).length) throw Error('duplicate test IDs ' + dup(tests).join(', '));
  if (dup(decisions).length) throw Error('duplicate decision IDs ' + dup(decisions).join(', '));
  const rows = [...brief.matchAll(/^\| (P\d+) \|.*\| ([^|]*) \|\s*$/gm)];
  if (!rows.length) throw Error('no confirmed requirements found');
  for (const [, id, cell] of rows) {
    const refs = expand(cell);
    const missing = refs.filter(r => !tests.includes(r));
    if (missing.length) throw Error(id + ' references unknown tests ' + missing.join(', '));
    if (!refs.length && !/review/i.test(cell)) throw Error(id + ' has no verification');
  }
  checkBoard(tests);
}
// Board rows: | ID | Task | Depends | Tests | Status |
function checkBoard(tests) {
  const body = read('docs/plan/board.md');
  const rows = [...body.matchAll(/^\| (M\d+-\d+) \|[^|]+\| ([^|]+) \| ([^|]+) \| ([^|]+) \|\s*$/gm)]
    .map(([, id, deps, cell, status]) => ({ id, deps: deps.trim() === '–' ? [] : deps.split(',').map(d => d.trim()),
      tests: expand(cell), status: status.trim() }));
  const byId = new Map(rows.map(r => [r.id, r]));
  if (byId.size !== rows.length) throw Error('duplicate board task IDs');
  const waiting = new Set([...body.matchAll(/^\| (M\d+-\d+) \| [^|]+ \|\s*$/gm)].map(m => m[1]));
  const covered = new Set();
  for (const r of rows) {
    if (!['todo', 'doing', 'blocked', 'done'].includes(r.status)) throw Error(r.id + ' has unknown status ' + r.status);
    for (const d of r.deps) {
      if (!byId.has(d)) throw Error(r.id + ' depends on unknown ' + d);
      if (rows.indexOf(byId.get(d)) >= rows.indexOf(r)) throw Error(r.id + ' depends on later task ' + d);
      if (['doing', 'done'].includes(r.status) && byId.get(d).status !== 'done') throw Error(r.id + ' started before ' + d + ' is done');
    }
    for (const t of r.tests) { if (!tests.includes(t)) throw Error(r.id + ' references unknown test ' + t); covered.add(t); }
    if (r.status === 'blocked' && !waiting.has(r.id)) throw Error(r.id + ' is blocked but not listed under Waiting on the owner');
  }
  const uncovered = tests.filter(t => !covered.has(t));
  if (uncovered.length) throw Error('acceptance cases without a board task: ' + uncovered.join(', '));
}

let selected = discover();
let cross = true;
if (mode) {
  let event;
  try { event = JSON.parse(fs.readFileSync(0, 'utf8')); }
  catch { console.error('Invalid hook JSON'); process.exit(1); }
  if (mode === '--stop' && event?.stop_hook_active === true) process.exit(0);
  if (mode === '--post') {
    const file = event?.tool_input?.file_path;
    if (typeof file !== 'string') process.exit(0);
    let abs = path.resolve(root, file);
    try { abs = fs.realpathSync(abs); } catch { /* deleted or not yet created */ }
    const target = local(abs) ? rel(abs) : null;
    selected = selected.filter(f => f === target);
    cross = ['docs/product/brief.md', 'docs/testing/acceptance.md', 'docs/architecture/decisions.md', 'docs/plan/board.md'].includes(target);
  }
}
const errors = [];
for (const file of selected) {
  try {
    const body = read(file);
    if (file.endsWith('.json')) checkSettings(body); else checkBody(file, body);
  } catch (e) { errors.push(file + ' — ' + (e.code || e.message)); }
}
if (cross) {
  try { checkCrossRefs(); } catch (e) { errors.push('requirement cross-check — ' + (e.code || e.message)); }
}
if (errors.length) {
  console.error('Resolve starter consistency issues or report the blocker.\n' + errors.join('\n'));
  process.exit(mode ? 2 : 1);
}
if (!mode) console.log('Passed ' + selected.length + ' file checks and requirement cross-check.');
