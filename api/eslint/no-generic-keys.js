import {
  allowedNamesMessages,
  allowedNamesSchema,
  createAllowedNames,
} from './allowed-names.js';
import { findWeakWord } from './generic-names.js';
import { getKeyName } from './key-name.js';
import { createLibraryKeyChecks } from './library-keys.js';

/**
 * @type {import("eslint").Rule.RuleModule}
 */
export const noGenericKeys = {
  meta: {
    type: 'suggestion',
    schema: allowedNamesSchema,
    messages: {
      ...allowedNamesMessages,
      generic:
        'Key "{{name}}" has the weak word "{{word}}"; spell it out or name it for the thing it holds. Keys declared by a library are exempt.',
    },
  },
  create(context) {
    const services = context.sourceCode.parserServices;
    if (!services?.program) return {};
    const { isExternalInBase, isExternalInContext } =
      createLibraryKeyChecks(services);
    const allowedNames = createAllowedNames(context);

    const report = (node, name) => {
      if (allowedNames.isAllowed(name)) return;
      context.report({
        node: node.key,
        messageId: 'generic',
        data: { name, word: findWeakWord(name) },
      });
    };

    return {
      'ObjectExpression > Property'(node) {
        const name = getKeyName(node);
        if (
          name !== undefined &&
          findWeakWord(name) !== undefined &&
          !isExternalInContext(node.parent, name)
        ) {
          report(node, name);
        }
      },
      'TSPropertySignature, PropertyDefinition, MethodDefinition, TSMethodSignature'(
        node,
      ) {
        const name = getKeyName(node);
        if (
          name !== undefined &&
          findWeakWord(name) !== undefined &&
          !isExternalInBase(node, name)
        ) {
          report(node, name);
        }
      },
      'Program:exit'(program) {
        allowedNames.reportUnused(program);
      },
    };
  },
};
