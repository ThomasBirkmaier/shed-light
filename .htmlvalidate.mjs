/** Every rule that html-validate recommends is on, and each finding fails the check. */

import { defineConfig } from 'html-validate';

export default defineConfig({
  root: true,
  extends: [
    'html-validate:standard',
    'html-validate:recommended',
    'html-validate:a11y',
    'html-validate:document',
  ],
  rules: {
    // The files of the page come from the same server as the page: who can change one can change all.
    'require-sri': ['error', { target: 'crossorigin' }],
  },
});
