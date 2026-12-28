/**
 * Returns the static name of a property or member key, or undefined for a computed or non-string key.
 * @param {{ computed: boolean, key: { type: string, name?: string, value?: unknown } }} node
 * @returns {string | undefined}
 */
export function getKeyName(node) {
  if (node.computed) return undefined;
  if (node.key.type === 'Identifier') return node.key.name;
  return node.key.type === 'Literal' && typeof node.key.value === 'string'
    ? node.key.value
    : undefined;
}
