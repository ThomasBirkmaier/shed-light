/** What the screen shows of the song, and how the panel behind the camera opens. */

import assert from 'node:assert/strict';
import { Screen } from '../site/js/screen.js';
import { SONG } from './song.js';
import { suite } from './suite.js';

/** The time between two pictures, in seconds. */
const FRAME = 1 / 60;

/**
 * Lets time go by, one picture after the other.
 *
 * @param {Screen} screen the screen
 * @param {number} seconds how much time
 */
function wait(screen, seconds) {
  for (let time = 0; time < seconds; time += FRAME) {
    screen.pass(FRAME);
  }
}

suite({
  'The stick stands still while the song flows': () => {
    const screen = new Screen(SONG, { isWide: true });
    screen.practice.place = 50;
    screen.practice.isPlaying = true;
    screen.pass(Infinity);
    const before = screen.x(screen.practice.place);
    wait(screen, 1);
    assert.ok(Math.abs(screen.x(screen.practice.place) - before) < 1e-6);
  },

  'Marked bars fill the notes, and the size from before comes back': () => {
    const screen = new Screen(SONG, { isWide: true });
    screen.zoom = 9;
    screen.practice.repeat({ from: 0, to: 128, kind: 'bars' });
    screen.pass(Infinity);
    const { x, width } = screen.stage;
    assert.ok(screen.x(0) > x);
    assert.ok(screen.x(128) < x + width);
    screen.practice.touchBars();
    screen.pass(Infinity);
    assert.ok(Math.abs(screen.view.scale - 9) < 1e-9);
  },

  'The view glides to another place': () => {
    const screen = new Screen(SONG, { isWide: true });
    screen.pass(Infinity);
    const { left } = screen.view;
    screen.practice.repeat({ from: 64, to: 128, kind: 'section' });
    screen.pass(FRAME);
    const first = screen.view.left;
    wait(screen, 1);
    assert.ok(first > left);
    assert.ok(first < screen.view.left);
  },

  'The notes stay within their smallest and largest size': () => {
    const screen = new Screen(SONG, { isWide: true });
    screen.zoom = 0;
    assert.equal(screen.zoom, 7);
    screen.zoom = 100;
    assert.equal(screen.zoom, 17);
  },

  'The panel comes out and makes room beside the notes': () => {
    const screen = new Screen(SONG, { isWide: true });
    const { x } = screen.stage;
    screen.isOpen = true;
    wait(screen, 2);
    assert.equal(screen.open, 1);
    assert.ok(screen.stage.x > x);
    assert.equal(screen.stage.x + screen.stage.width, 926);
  },

  'The play sign goes when the song plays': () => {
    const screen = new Screen(SONG, { isWide: false });
    assert.equal(screen.sign, 1);
    screen.practice.isPlaying = true;
    wait(screen, 0.3);
    assert.equal(screen.sign, 0);
  },

  'The other controls grow pale while a finger holds one': () => {
    const screen = new Screen(SONG, { isWide: false });
    screen.held = 'drums';
    wait(screen, 0.3);
    assert.equal(screen.strength('drums'), 1);
    assert.equal(screen.strength('tempo'), 0.4);
    screen.held = null;
    wait(screen, 0.3);
    assert.equal(screen.strength('tempo'), 1);
  },

  'Each place of the song has its point below the notes': () => {
    for (const isWide of [true, false]) {
      const screen = new Screen(SONG, { isWide });
      assert.ok(Math.abs(screen.songPlace(screen.songPoint(70).x) - 70) < 1e-9);
      assert.ok(screen.songPoint(SONG.end).x < screen.size.width);
    }
  },
});
