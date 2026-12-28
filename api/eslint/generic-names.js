// Whole names that say nothing about what a variable or property holds; name it for the thing it is.
export const GENERIC_NAMES = [
  ...[
    'data',
    'info',
    'thing',
    'stuff',
    'foo',
    'bar',
    'baz',
    'misc',
    'helper',
    'helpers',
  ],
  ...[
    'result',
    'results',
    'row',
    'rows',
    'item',
    'items',
    'value',
    'values',
    'entry',
    'entries',
  ],
  ...['list', 'object', 'array', 'string', 'handle', 'process', 'flag'],
];

/**
 * Short forms of a plain word, matched as a whole name and as one word inside a camelCase name (`userCfg`).
 * Standard initialisms stay allowed: id, url, uri, uuid, csv, pdf, qr, otp, api, html, json, sql.
 */
export const ABBREVIATIONS = [
  ...[
    'err',
    'ev',
    'el',
    'elem',
    'res',
    'ret',
    'tmp',
    'temp',
    'val',
    'vals',
    'obj',
    'arr',
  ],
  ...[
    'str',
    'num',
    'int',
    'bool',
    'cb',
    'fn',
    'func',
    'proc',
    'cmd',
    'ctx',
    'tx',
    'db',
  ],
  ...[
    'req',
    'resp',
    'cfg',
    'conf',
    'config',
    'configs',
    'btn',
    'idx',
    'cnt',
    'msg',
    'evt',
  ],
  ...[
    'opt',
    'opts',
    'usr',
    'acc',
    'cur',
    'curr',
    'prev',
    'dir',
    'dirs',
    'src',
    'dest',
    'dst',
  ],
  ...[
    'pkg',
    'attr',
    'attrs',
    'arg',
    'args',
    'qty',
    'amt',
    'addr',
    'doc',
    'docs',
    'repo',
  ],
  ...[
    'impl',
    'util',
    'utils',
    'lib',
    'len',
    'ts',
    'pw',
    'pwd',
    'tbl',
    'col',
    'cols',
    'desc',
  ],
  ...['avg', 'calc', 'fmt', 'cmp', 'ptr', 'buf', 'ver', 'init'],
];

const abbreviations = new Set(ABBREVIATIONS);
const genericNames = new Set(GENERIC_NAMES);
// Splits `HTTPServer`, `userCfg`, `order_idx2` into words.
const WORD = /[A-Z]+(?![a-z])|[A-Z]?[a-z]+|\d+/gu;

/**
 * Returns the word that makes a declared name or key weak, or undefined when the name is fine.
 * @param {string} name
 * @returns {string | undefined}
 */
export function findWeakWord(name) {
  const bare = name.replace(/^_+/u, '');
  if (genericNames.has(bare)) return bare;
  if (bare.length === 1) return bare;
  const words = (bare.match(WORD) ?? []).map((word) => word.toLowerCase());
  return words.find((word) => abbreviations.has(word));
}
