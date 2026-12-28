import security from 'eslint-plugin-security';

/**
 * Security rules shared by every preset. `detect-object-injection` flags every obj[key] access, which is a near-100% false positive in TypeScript code.
 * @type {import("eslint").Linter.Config[]}
 */
export const securityConfiguration = [
  security.configs.recommended,
  { rules: { 'security/detect-object-injection': 'off' } },
];
