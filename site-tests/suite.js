/**
 * Runs tests in a random order. A test that needs what another one left behind then fails soon. The
 * order comes from a number that each run prints; `SEED` brings the same order back.
 */

import { createHash } from 'node:crypto';
import { test } from 'node:test';

/** The number from which the order comes. */
export const SEED = process.env['SEED'] ?? String(Math.random()).slice(2);

/**
 * Puts names into a random order.
 *
 * @param {readonly string[]} names the names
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
 * Takes the tests of a file.
 *
 * @param {Record<string, () => void | Promise<void>>} tests the tests, by what they check
 */
export function suite(tests) {
  for (const name of shuffle(Object.keys(tests))) {
    test(name, tests[name]);
  }
}
