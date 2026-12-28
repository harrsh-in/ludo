import {
  allowedNamesMessages,
  allowedNamesSchema,
  createAllowedNames,
} from './allowed-names.js';
import { getKeyName } from './key-name.js';
import { createLibraryKeyChecks } from './library-keys.js';

const QUESTION_PREFIX =
  /^(?:is|has|can|should|will|did|was|does|allows|needs|requires|includes|matches|wants)(?:[A-Z\d]|$)/u;
const QUESTION_PREFIX_UPPER =
  /^(?:IS|HAS|CAN|SHOULD|WILL|DID|WAS|DOES|ALLOWS|NEEDS|REQUIRES|INCLUDES|MATCHES|WANTS)(?:_|$)/u;
// `schema.pick({ id: true })` names schema keys; the `true` is a mask, not a declared boolean.
const MASK_METHODS = new Set(['omit', 'partial', 'pick', 'required']);
// Drizzle `findFirst({ columns: { id: true } })` and `with: { lines: true }` name table columns and relations.
const QUERY_MASK_KEYS = new Set(['columns', 'with']);
const CHECKED_DEFINITIONS = new Set(['Parameter', 'Variable']);
const BOOLEAN_TYPES = new Set(['boolean', 'true', 'false']);
// Schema builders whose keys hold booleans even though the key's own type is a builder.
const BOOLEAN_BUILDERS = new Set([
  'boolean',
  'z.boolean',
  'z.stringbool',
  'z.coerce.boolean',
]);

function getCalleePath(callee) {
  if (callee.type === 'Identifier') return callee.name;
  if (
    callee.type === 'MemberExpression' &&
    !callee.computed &&
    callee.property.type === 'Identifier'
  ) {
    const head =
      callee.object.type === 'CallExpression'
        ? undefined
        : getCalleePath(callee.object);
    return head === undefined ? undefined : `${head}.${callee.property.name}`;
  }
  return undefined;
}

// `z.boolean().default(false)` and `boolean().notNull()` start from a boolean builder call.
function startsFromBooleanBuilder(node) {
  let current = node;
  while (current?.type === 'CallExpression') {
    const path = getCalleePath(current.callee);
    if (path !== undefined) return BOOLEAN_BUILDERS.has(path);
    current =
      current.callee.type === 'MemberExpression'
        ? current.callee.object
        : undefined;
  }
  return false;
}

/**
 * Flags a declared boolean whose name does not read as a question (`isPaid`, `hasHost`, `canSettle`).
 * @type {import("eslint").Rule.RuleModule}
 */
export const booleanNames = {
  meta: {
    type: 'suggestion',
    schema: allowedNamesSchema,
    messages: {
      ...allowedNamesMessages,
      question:
        'Boolean "{{name}}" must read as a question; start it with is, has, can, should, will, did, was, does, allows, needs, requires, includes, matches or wants. A name a library forces is aliased instead.',
    },
  },
  create(context) {
    const services = context.sourceCode.parserServices;
    if (!services?.program) return {};
    const { checker, isExternalInBase, isExternalInContext } =
      createLibraryKeyChecks(services);
    const allowedNames = createAllowedNames(context);

    const isBooleanNode = (node) => {
      const type = checker.getTypeAtLocation(
        services.esTreeNodeToTSNodeMap.get(node),
      );
      return BOOLEAN_TYPES.has(
        checker.typeToString(checker.getNonNullableType(type)),
      );
    };
    const isQuestion = (name) => {
      const bare = name.replace(/^_+/u, '');
      return /^[A-Z][A-Z\d_]*$/u.test(bare)
        ? QUESTION_PREFIX_UPPER.test(bare)
        : QUESTION_PREFIX.test(bare);
    };
    const isMask = (objectExpression) => {
      const owner = objectExpression.parent;
      if (owner?.type === 'Property') {
        return (
          !owner.computed &&
          owner.key.type === 'Identifier' &&
          QUERY_MASK_KEYS.has(owner.key.name)
        );
      }
      return (
        owner?.type === 'CallExpression' &&
        owner.callee.type === 'MemberExpression' &&
        owner.callee.property.type === 'Identifier' &&
        MASK_METHODS.has(owner.callee.property.name)
      );
    };
    const report = (node, name) => {
      if (allowedNames.isAllowed(name)) return;
      context.report({ node, messageId: 'question', data: { name } });
    };

    return {
      'Program:exit'(program) {
        for (const scope of context.sourceCode.scopeManager?.scopes ?? []) {
          for (const variable of scope.variables) {
            const definition = variable.defs[0];
            const identifier = variable.identifiers[0];
            if (definition === undefined || identifier === undefined) continue;
            if (
              !CHECKED_DEFINITIONS.has(definition.type) ||
              isQuestion(variable.name)
            )
              continue;
            if (isBooleanNode(identifier)) report(identifier, variable.name);
          }
        }
        allowedNames.reportUnused(program);
      },
      'TSPropertySignature, PropertyDefinition'(node) {
        const name = getKeyName(node);
        if (
          name === undefined ||
          isQuestion(name) ||
          isExternalInBase(node, name)
        )
          return;
        if (isBooleanNode(node)) report(node.key, name);
      },
      'ObjectExpression > Property'(node) {
        const name = getKeyName(node);
        if (
          name === undefined ||
          node.shorthand ||
          node.kind !== 'init' ||
          isQuestion(name)
        )
          return;
        if (isMask(node.parent)) return;
        const isSchemaKey = startsFromBooleanBuilder(node.value);
        if (!isSchemaKey && !isBooleanNode(node.value)) return;
        if (!isSchemaKey && isExternalInContext(node.parent, name)) return;
        report(node.key, name);
      },
    };
  },
};
