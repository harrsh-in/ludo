import { createNodeResolver } from 'eslint-plugin-import-x';

import { createNodeConfiguration } from './eslint/node.js';

export default [
  { ignores: ['drizzle/**'] },
  ...createNodeConfiguration({
    tsconfigRootDir: import.meta.dirname,
    sourceType: 'module',
    isSecurityEnabled: true,
  }),
  {
    // Fastify logs its errors under this key.
    files: ['src/lib/logger.ts'],
    rules: { 'ludo/no-generic-keys': ['error', { allow: ['err'] }] },
  },
  { settings: { 'import-x/resolver-next': [createNodeResolver()] } },
];
