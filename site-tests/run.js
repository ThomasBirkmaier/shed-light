/** Runs every test of the product page: `npm run test:site`. */

import { spawnSync } from 'node:child_process';
import { readdirSync } from 'node:fs';
import { SEED, shuffle } from './suite.js';

/** The files with tests, in a random order. */
const files = shuffle(readdirSync(import.meta.dirname).filter((name) => name.endsWith('.test.js')));

process.env['SEED'] = SEED;
process.stdout.write(`The order comes from SEED=${SEED}\n`);
process.exitCode =
  spawnSync(process.execPath, ['--test', '--test-reporter=spec', ...files], {
    cwd: import.meta.dirname,
    stdio: 'inherit',
  }).status ?? 1;
