/**
 * Every rule of ESLint and typescript-eslint is on, and each finding fails the check. A rule that is
 * off or relaxed stands here with its reason. The types stand in the comments of the code, where
 * TypeScript reads them.
 */

import js from '@eslint/js';
import { defineConfig } from 'eslint/config';
import jsdoc from 'eslint-plugin-jsdoc';
import tseslint from 'typescript-eslint';

export default defineConfig(
  js.configs.all,
  tseslint.configs.all,
  jsdoc.configs['flat/all-typescript-flavor-error'],
  {
    linterOptions: { reportUnusedDisableDirectives: 'error', reportUnusedInlineConfigs: 'error' },
    languageOptions: {
      parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname },
    },
    rules: {
      // These ask for words that only TypeScript has. The rules of jsdoc do the same for comments.
      '@typescript-eslint/explicit-function-return-type': 'off',
      '@typescript-eslint/explicit-member-accessibility': 'off',
      '@typescript-eslint/explicit-module-boundary-types': 'off',
      '@typescript-eslint/prefer-readonly': 'off',
      // The types of the browser, such as a canvas, are not read-only.
      '@typescript-eslint/prefer-readonly-parameter-types': 'off',
      // TypeScript finds every unknown name itself. To the page, only a browser is known:
      // `tsconfig.site.json` checks it again without the types of Node.
      'no-undef': 'off',
      // The numbers of a drawing are places and sizes; the name next to them says of what.
      '@typescript-eslint/no-magic-numbers': 'off',
      // The alphabet would put `height` before `width` and `x` behind both.
      'sort-keys': 'off',
      // A value that is chosen once can stay a constant.
      'no-ternary': 'off',
      // A type of JSDoc in the middle of a line is a comment.
      'no-inline-comments': 'off',
      // `typeof` would hide a wrong name, and no-shadow-restricted-names keeps `undefined` what it is.
      'no-undefined': 'off',
      // A drawing is a list of strokes; the number of lines limits it.
      'max-statements': 'off',
      // Coordinates have no better names.
      'id-length': ['error', { exceptions: ['x', 'y'] }],
      // One declaration for each name, so that each can have its comment.
      'one-var': ['error', 'never'],
      // A name can be used above its function: the public part of a file comes last.
      'func-style': ['error', 'declaration'],
      '@typescript-eslint/no-use-before-define': ['error', { functions: false }],
      // Lines of comments are welcome.
      'max-lines': ['error', { max: 300, skipBlankLines: true, skipComments: true }],
      // Imports are sorted by their file, which the names in the braces do not show.
      'sort-imports': ['error', { ignoreDeclarationSort: true }],
      // The test runner waits for its tests itself.
      '@typescript-eslint/no-floating-promises': [
        'error',
        { allowForKnownSafeCalls: [{ from: 'package', name: 'test', package: 'node:test' }] },
      ],
      // The names of rules are not our own, and those of tests are sentences.
      '@typescript-eslint/naming-convention': [
        'error',
        { selector: 'default', format: ['camelCase'] },
        { selector: 'variable', format: ['camelCase', 'UPPER_CASE'] },
        { selector: 'typeLike', format: ['PascalCase'] },
        {
          selector: ['objectLiteralProperty', 'objectLiteralMethod'],
          modifiers: ['requiresQuotes'],
          format: null,
        },
      ],
      // An empty line sets the text apart from the tags.
      'jsdoc/tag-lines': ['error', 'never', { startLines: 1 }],
      // The words behind a tag go on after its name, without a hyphen.
      'jsdoc/require-description-complete-sentence': 'off',
      'jsdoc/require-hyphen-before-param-description': ['error', 'never'],
      // What a promise can fail with is worth a tag, too.
      'jsdoc/check-tag-names': ['error', { definedTags: ['rejects'] }],
      // The tests show how each function is used.
      'jsdoc/require-example': 'off',
      // The first comment of a file says what it holds, without a tag.
      'jsdoc/require-file-overview': 'off',
      // A comment inside of a function explains a line and not the name behind it.
      'jsdoc/convert-to-jsdoc-comments': 'off',
      // Types look like the code around them.
      'jsdoc/type-formatting': [
        'error',
        { objectFieldSeparator: 'comma', objectTypeBracketSpacing: ' ', stringQuotes: 'single' },
      ],
      'jsdoc/require-jsdoc': [
        'error',
        {
          contexts: [
            'ClassDeclaration',
            'FunctionDeclaration',
            'MethodDefinition[kind!="set"]',
            'PropertyDefinition[key.type!="PrivateIdentifier"]',
            'Program > VariableDeclaration',
          ],
        },
      ],
    },
  },
);
