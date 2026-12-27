/** The show at the top of the page: each step does what its words on the page say. */

import assert from 'node:assert/strict';
import { Screen } from '../site/js/screen.js';
import { STEPS, Show } from '../site/js/show.js';
import { readScore } from './score.js';
import { suite } from './suite.js';

/** The time between two pictures, in seconds. */
const FRAME = 1 / 60;

/** No step takes longer than this, in seconds. */
const LONGEST = 40;

/** Both ways to hold the iPhone. */
const SHAPES = [{ isWide: true }, { isWide: false }];

/**
 * Runs one step until the next one begins.
 *
 * @param {number} index the place of the step
 * @param {{ isWide: boolean }} shape whether the iPhone lies on its side
 * @param {(screen: Screen) => void} look is called after each picture
 * @returns {number} the place of the step that follows
 */
function runStep(index, shape, look) {
  const screen = new Screen(readScore(), shape);
  let told = -1;
  const show = new Show(screen, (step) => {
    told = step;
  });
  show.go(index);
  screen.pass(Infinity);
  for (let time = 0; time < LONGEST; time += FRAME) {
    show.pass(FRAME);
    if (told !== index) {
      return told;
    }
    screen.pass(FRAME);
    look(screen);
  }
  throw new Error(`Step ${index} does not end`);
}

suite({
  'Each step leads to the next one, and the last one to the first': () => {
    for (const shape of SHAPES) {
      for (const index of STEPS.keys()) {
        const next = runStep(index, shape, ({ finger, practice, view }) => {
          assert.ok(
            [finger.point.x, finger.point.y, practice.place, view.left].every(Number.isFinite),
          );
        });
        assert.equal(next, (index + 1) % STEPS.length);
      }
    }
  },

  'The first step plays the song past the fill': () => {
    let last = 0;
    runStep(0, { isWide: true }, ({ practice }) => {
      assert.equal(practice.loop, null);
      last = practice.place;
    });
    assert.ok(last > 192);
  },

  'The second step marks two bars, which then repeat': () => {
    for (const shape of SHAPES) {
      let isMarked = false;
      let rounds = 0;
      let last = 0;
      runStep(1, shape, ({ marking, practice }) => {
        isMarked ||= marking !== null;
        if (practice.loop && practice.isPlaying) {
          assert.deepEqual(practice.loop, { from: 160, to: 192, kind: 'bars' });
          rounds += practice.place < last ? 1 : 0;
        }
        last = practice.place;
      });
      assert.ok(isMarked);
      assert.ok(rounds >= 1);
    }
  },

  'The third step brings the tempo down to 80 while the bars repeat': () => {
    for (const shape of SHAPES) {
      /** @type {Set<number>} */
      const tempos = new Set();
      let last = 0;
      runStep(2, shape, ({ practice }) => {
        assert.ok(practice.isPlaying);
        tempos.add(practice.tempo);
        last = practice.tempo;
      });
      assert.equal(last, 80);
      assert.ok(tempos.size > 5);
    }
  },

  'The fourth step mutes the band and nothing else': () => {
    for (const shape of SHAPES) {
      /** @type {import('../site/js/practice.js').Practice['isMuted'] | null} */
      let isMuted = null;
      runStep(3, shape, ({ practice }) => {
        ({ isMuted } = practice);
      });
      assert.deepEqual(isMuted, { song: true, drums: false, click: false });
    }
  },

  'The last step repeats the verse and then lets the song go on': () => {
    /** @type {Set<string>} */
    const seen = new Set();
    let last = 0;
    runStep(4, { isWide: true }, ({ practice }) => {
      seen.add(practice.loop?.kind ?? 'song');
      last = practice.place;
    });
    assert.deepEqual([...seen], ['bars', 'section', 'song']);
    assert.ok(last > 192);
  },

  'A touch ends the show and leaves the song as it is': () => {
    const screen = new Screen(readScore(), { isWide: true });
    /** @type {number[]} */
    const begun = [];
    const show = new Show(screen, (index) => {
      begun.push(index);
    });
    show.go(2);
    for (let time = 0; time < 1.4; time += FRAME) {
      show.pass(FRAME);
      screen.pass(FRAME);
    }
    show.stop();
    const { place, tempo } = screen.practice;
    show.pass(FRAME);
    assert.deepEqual(begun, [2]);
    assert.equal(screen.finger.presence, 0);
    assert.equal(screen.held, null);
    assert.deepEqual([screen.practice.place, screen.practice.tempo], [place, tempo]);
  },
});
