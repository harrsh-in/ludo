import js from '@eslint/js';
import markdown from '@eslint/markdown';
import tseslint from 'typescript-eslint';

/**
 * Lints Markdown files and the code blocks inside them.
 * Code blocks get the non-type-checked recommended rules.
 * @type {import("eslint").Linter.Config[]}
 */
export const markdownConfiguration = [
  ...markdown.configs.recommended,
  ...markdown.configs.processor,
  {
    files: ['**/*.md/**'],
    ...js.configs.recommended,
  },
  ...tseslint.configs.strict.map((strictConfiguration) => ({
    ...strictConfiguration,
    files: ['**/*.md/**/*.{ts,tsx}'],
  })),
  {
    files: ['**/*.md/**'],
    // Snippets are partial, so unused names and non-null assertions are not errors.
    rules: {
      '@typescript-eslint/no-unused-vars': 'off',
      '@typescript-eslint/no-non-null-assertion': 'off',
      'no-unused-vars': 'off',
      'no-undef': 'off',
    },
  },
];
