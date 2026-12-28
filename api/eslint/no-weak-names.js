import {
  allowedNamesMessages,
  allowedNamesSchema,
  createAllowedNames,
} from './allowed-names.js';
import { findWeakWord } from './generic-names.js';

// Imports take the name the library or file exports.
const CHECKED_DEFINITIONS = new Set([
  'ClassName',
  'FunctionName',
  'Parameter',
  'TSEnumName',
  'Type',
  'Variable',
]);

// `declare module 'library' { ... }` merges into the library's own declarations, so its names are fixed.
const isLibraryAugmentation = (node) => {
  for (let ancestor = node?.parent; ancestor; ancestor = ancestor.parent) {
    if (
      ancestor.type === 'TSModuleDeclaration' &&
      ancestor.id.type === 'Literal'
    )
      return true;
  }
  return false;
};

/**
 * Flags a declared name that is a single letter, a generic word or contains a short form of a plain word.
 * @type {import("eslint").Rule.RuleModule}
 */
export const noWeakNames = {
  meta: {
    type: 'suggestion',
    schema: allowedNamesSchema,
    messages: {
      ...allowedNamesMessages,
      weak: 'Name "{{name}}" has the weak word "{{word}}"; spell it out or name it for the thing it is.',
    },
  },
  create(context) {
    const allowedNames = createAllowedNames(context);

    return {
      'Program:exit'(program) {
        for (const scope of context.sourceCode.scopeManager?.scopes ?? []) {
          for (const variable of scope.variables) {
            const definition = variable.defs[0];
            if (
              definition === undefined ||
              !CHECKED_DEFINITIONS.has(definition.type)
            )
              continue;
            if (isLibraryAugmentation(definition.node)) continue;
            const word = findWeakWord(variable.name);
            if (word === undefined || allowedNames.isAllowed(variable.name))
              continue;
            context.report({
              node: variable.identifiers[0] ?? definition.name,
              messageId: 'weak',
              data: { name: variable.name, word },
            });
          }
        }
        allowedNames.reportUnused(program);
      },
    };
  },
};
