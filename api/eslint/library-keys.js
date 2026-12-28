// Library types fix their own key names.
const EXTERNAL_SOURCE = /[\\/]node_modules[\\/]/u;

const isExternal = (symbol) =>
  symbol?.declarations?.some((declaration) =>
    EXTERNAL_SOURCE.test(declaration.getSourceFile().fileName),
  ) ?? false;

/**
 * Type-aware checks for whether a key is declared by a library, shared by the key and boolean name rules.
 * @param {import("@typescript-eslint/parser").ParserServices} services
 */
export function createLibraryKeyChecks(services) {
  const checker = services.program.getTypeChecker();

  const isExternalInContext = (objectExpression, name) => {
    const type = checker.getContextualType(
      services.esTreeNodeToTSNodeMap.get(objectExpression),
    );
    const parts = type?.isUnion() ? type.types : [type];
    return parts.some(
      (part) =>
        part !== undefined && isExternal(checker.getPropertyOfType(part, name)),
    );
  };

  const isExternalInBase = (member, name) => {
    const declaration = services.esTreeNodeToTSNodeMap.get(member).parent;
    const type = checker.getTypeAtLocation(declaration);
    const bases = type.isClassOrInterface() ? checker.getBaseTypes(type) : [];
    return bases.some((base) =>
      isExternal(checker.getPropertyOfType(base, name)),
    );
  };

  return { checker, isExternalInBase, isExternalInContext };
}
