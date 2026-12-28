import globals from 'globals';

import { baseConfiguration, prettierConfiguration } from './base.js';
import { securityConfiguration } from './security.js';

/**
 * A custom ESLint configuration for Node.js packages/apps. Security rules are on unless `isSecurityEnabled` is false.
 * @param {{ tsconfigRootDir?: string, sourceType?: "module" | "commonjs" | "script", isSecurityEnabled?: boolean }} [options]
 * @returns {import("eslint").Linter.Config[]}
 */
export function createNodeConfiguration({
  tsconfigRootDir: rootDirectory,
  sourceType = 'module',
  isSecurityEnabled = true,
} = {}) {
  return [
    ...baseConfiguration,
    ...(isSecurityEnabled ? securityConfiguration : []),
    {
      languageOptions: {
        sourceType,
        globals: {
          ...globals.node,
        },
        parserOptions: {
          tsconfigRootDir: rootDirectory,
        },
      },
    },
    prettierConfiguration,
  ];
}
