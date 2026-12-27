/** What repeats after which touch, as in the tests of the app for the marked bars and a section. */

import { Loops } from '../site/js/loops.js';
import { assert, suite } from './suite.js';

/** Two marked bars in the verse. */
const BARS = { from: 16, to: 48 };

/** The section around them. */
const VERSE = { from: 0, to: 64 };

/** The section after it. */
const CHORUS = { from: 64, to: 128 };

suite({
  'After a section, the marked bars in it repeat again': () => {
    const loops = new Loops();
    loops.mark(BARS);
    loops.touchSection(VERSE);
    assert.deepEqual(loops.now, { ...VERSE, kind: 'section' });
    assert.deepEqual(loops.resting, [{ ...BARS, isWaiting: true, isLifted: true }]);
    loops.touchSection(VERSE);
    assert.deepEqual(loops.now, { ...BARS, kind: 'bars' });
    assert.deepEqual(loops.resting, []);
  },

  'After a section, the song goes on if the marked bars are off': () => {
    const loops = new Loops();
    loops.mark(BARS);
    loops.toggle(20);
    loops.touchSection(VERSE);
    assert.deepEqual(loops.resting, [{ ...BARS, isWaiting: false, isLifted: true }]);
    loops.touchSection(VERSE);
    assert.equal(loops.now, null);
  },

  'Marked bars go off if another part of the song repeats': () => {
    const loops = new Loops();
    loops.mark(BARS);
    loops.touchSection(CHORUS);
    assert.deepEqual(loops.resting, [{ ...BARS, isWaiting: false, isLifted: false }]);
    loops.touchSection(CHORUS);
    assert.equal(loops.now, null);
  },

  'A tap above the notes goes from a section to the marked bars in it': () => {
    const loops = new Loops();
    loops.mark(BARS);
    loops.touchSection(VERSE);
    assert.ok(loops.toggle(60));
    assert.deepEqual(loops.now, { ...BARS, kind: 'bars' });
  },

  'A tap above the notes lets go of a section without marked bars and brings it back': () => {
    const loops = new Loops();
    loops.touchSection(CHORUS);
    assert.ok(loops.toggle(70));
    assert.equal(loops.now, null);
    assert.deepEqual(loops.resting, [{ ...CHORUS, isWaiting: false, isLifted: false }]);
    assert.ok(loops.toggle(10));
    assert.deepEqual(loops.now, { ...CHORUS, kind: 'section' });
  },

  'With marked bars and a section elsewhere, a tap brings back what it touches': () => {
    const loops = new Loops();
    loops.mark(BARS);
    loops.touchSection(CHORUS);
    loops.release();
    loops.toggle(100);
    assert.deepEqual(loops.now, { ...CHORUS, kind: 'section' });
    loops.release();
    loops.toggle(20);
    assert.deepEqual(loops.now, { ...BARS, kind: 'bars' });
  },

  'Without anything to bring back, a tap changes nothing': () => {
    const loops = new Loops();
    assert.equal(loops.toggle(20), false);
    assert.equal(loops.now, null);
    assert.deepEqual(loops.resting, []);
  },
});
