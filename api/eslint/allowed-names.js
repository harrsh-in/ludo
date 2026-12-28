/**
 * Option shared by the naming rules: exact names a library reads (Better Auth `emailVerified`, Next `config`) that one file may keep.
 * Everything else in that file stays checked, and an entry the file does not need is reported.
 */
export const allowedNamesSchema = [
  {
    type: 'object',
    properties: {
      allow: {
        type: 'array',
        items: { type: 'string' },
        minItems: 1,
        uniqueItems: true,
      },
    },
    additionalProperties: false,
  },
];

export const allowedNamesMessages = {
  unusedAllow:
    'Allowed name "{{name}}" is not needed in this file; remove it from the allow list.',
};

/**
 * @param {import("eslint").Rule.RuleContext} context
 */
export function createAllowedNames(context) {
  const [options] = context.options;
  const allowedNames = new Set(options?.allow ?? []);
  const usedNames = new Set();

  return {
    // Returns true for an allowed name and records that the entry was needed.
    isAllowed(name) {
      if (!allowedNames.has(name)) return false;
      usedNames.add(name);
      return true;
    },
    reportUnused(programNode) {
      for (const name of allowedNames) {
        if (usedNames.has(name)) continue;
        context.report({
          node: programNode,
          messageId: 'unusedAllow',
          data: { name },
        });
      }
    },
  };
}
