/** The song of the page, as visitors get it. */

import { readFileSync } from 'node:fs';
import { isScore } from '../site/js/notes.js';

/** @typedef {import('../site/js/notes.js').Score} Score */

/**
 * Reads the song.
 *
 * @returns {Score} the song
 * @throws {TypeError} if the file holds something else
 */
export function readScore() {
  const file = new URL('../site/data/song.json', import.meta.url);
  /** @type {unknown} */
  const score = JSON.parse(readFileSync(file, 'utf8'));
  if (!isScore(score)) {
    throw new TypeError('The file holds no song');
  }
  return score;
}
