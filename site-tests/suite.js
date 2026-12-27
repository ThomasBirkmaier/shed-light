/**
 * Runs tests in a random order. A test that needs what another one left behind then fails soon. The
 * order comes from a number that each run prints; `SEED` brings the same order back. A test that
 * checks nothing fails.
 */

import strict from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { test } from 'node:test';

/** The number from which the order comes. */
export const SEED = process.env['SEED'] ?? String(Math.random()).slice(2);

/** How often the test that runs has asked for a check. */
let checks = 0;

/**
 * The checks of Node, counted.
 *
 * @type {typeof strict}
 */
export const assert = new Proxy(strict, {
  get(target, name) {
    checks += 1;
    return /** @type {unknown} */ (Reflect.get(target, name));
  },
});

/**
 * Puts names into a random order.
 *
 * @param {readonly string[]} names what the tests check
 * @returns {string[]} the same names, always in the same order for one seed
 */
export function shuffle(names) {
  const keys = new Map(
    names.map((name) => [name, createHash('sha256').update(`${SEED} ${name}`).digest('hex')]),
  );
  return names.toSorted((first, second) =>
    String(keys.get(first)).localeCompare(String(keys.get(second))),
  );
}

/**
 * Runs one test.
 *
 * @param {(() => void | Promise<void>) | undefined} check the test
 */
async function run(check) {
  checks = 0;
  await check?.();
  strict.notEqual(checks, 0, 'This test checks nothing');
}

/**
 * Takes the tests of a file.
 *
 * @param {Record<string, () => void | Promise<void>>} tests the tests, by what they check
 */
export function suite(tests) {
  for (const name of shuffle(Object.keys(tests))) {
    test(name, async () => run(tests[name]));
  }
}
