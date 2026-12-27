/** The file with the song: the page can only draw it if both ends of the zoom fit together. */

import { isScore } from '../site/js/notes.js';
import { readScore } from './score.js';
import { assert, suite } from './suite.js';

/** @typedef {import('../site/js/notes.js').Stage['sounds'][number]} Sound */
/** @typedef {import('../site/js/sheet.js').Mark} Mark */

/**
 * Checks that two drawings hold the same marks, only of another size.
 *
 * @param {readonly Mark[]} far the marks at one end of the zoom
 * @param {readonly Mark[]} near the marks at the other end
 */
function assertPairs(far, near) {
  assert.equal(far.length, near.length);
  for (const [index, mark] of far.entries()) {
    const other = near[index] ?? [];
    assert.equal(mark.length, other.length);
    assert.deepEqual(mark.slice(0, 2), other.slice(0, 2), `kind and tint of mark ${index}`);
  }
}

suite({
  'Both ends of the zoom hold the same marks': () => {
    const { wide, tall } = readScore();
    for (const stages of [wide, tall]) {
      const [far, near] = stages;
      assert.ok(far && near && far.scale < near.scale);
      assertPairs(far.ground, near.ground);
      assertPairs(far.hits, near.hits);
      assertPairs(far.names, near.names);
      assert.equal(far.sounds.length, near.sounds.length);
      for (const [index, [from, to, marks]] of far.sounds.entries()) {
        /** @type {Sound} */
        const other = near.sounds[index] ?? [0, 0, []];
        assert.deepEqual([from, to], [other[0], other[1]]);
        assertPairs(marks, other[2]);
      }
    }
  },

  'Bars and sections follow each other without a gap': () => {
    const { bars, sections, end } = readScore();
    for (const parts of [bars, sections]) {
      let last = 0;
      for (const [from, to] of parts) {
        assert.equal(from, last);
        last = to;
      }
      assert.equal(last, end);
    }
  },

  'Every mark has a color for light and dark': () => {
    const { tints, wide, tall, miniWide, miniTall } = readScore();
    const drawings = [...wide, ...tall, ...miniWide, ...miniTall];
    const used = new Set(
      drawings.flatMap(({ ground, hits }) => [...ground, ...hits]).map(([, tint]) => tint),
    );
    for (const tint of used) {
      const colors = tints[tint] ?? [];
      assert.equal(colors.length, 2);
      assert.ok(colors.every((color) => /^#[\dA-F]{6}$/u.test(color)));
    }
  },

  'Something else is no song': () => {
    assert.ok(!isScore(null));
    assert.ok(!isScore({ end: 1 }));
  },
});
