import { markdownConfiguration } from './eslint/markdown.js';

export default [
  { ignores: ['**/node_modules/**', '**/dist/**'] },
  ...markdownConfiguration,
];
