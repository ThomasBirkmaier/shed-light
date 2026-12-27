/** A small song for the tests: a verse and a chorus with four bars each. */

/** @typedef {import('../site/js/practice.js').Song} Song */

/**
 * The song. Its bars have sixteen places each.
 *
 * @type {Song}
 */
export const SONG = {
  end: 128,
  sections: [
    [0, 64, 'Verse'],
    [64, 128, 'Chorus'],
  ],
  bars: [0, 1, 2, 3, 4, 5, 6, 7].map((index) => [index * 16, index * 16 + 16, (index % 4) + 1, 4]),
};
