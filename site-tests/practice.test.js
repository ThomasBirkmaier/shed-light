/** What repeats, how fast the song plays and where it is. */

import assert from 'node:assert/strict';
import { Practice, originalTempo, shareOfTempo } from '../site/js/practice.js';
import { SONG } from './song.js';
import { suite } from './suite.js';

suite({
  'The song stands still until it plays': () => {
    const practice = new Practice(SONG);
    practice.pass(1);
    assert.equal(practice.place, 0);
  },

  'A minute holds as many quarters as the tempo says': () => {
    const practice = new Practice({ ...SONG, end: 1000 });
    practice.isPlaying = true;
    practice.pass(60 / practice.tempo);
    assert.ok(Math.abs(practice.place - 4) < 1e-9);
  },

  'Marked bars start again without losing time': () => {
    const practice = new Practice(SONG);
    practice.repeat({ from: 16, to: 48, kind: 'bars' });
    assert.equal(practice.place, 16);
    practice.isPlaying = true;
    // Two bars have eight quarters; one more follows in the next round.
    practice.pass((9 * 60) / practice.tempo);
    assert.ok(Math.abs(practice.place - 20) < 1e-9);
  },

  'The whole song starts again at its end': () => {
    const practice = new Practice(SONG);
    practice.isPlaying = true;
    practice.pass((33 * 60) / practice.tempo);
    assert.ok(Math.abs(practice.place - 4) < 1e-9);
  },

  'A tap on a section repeats it, and another one lets the song go on': () => {
    const practice = new Practice(SONG);
    practice.touchSection(70);
    assert.deepEqual(practice.loop, { from: 64, to: 128, kind: 'section' });
    practice.touchSection(100);
    assert.equal(practice.loop, null);
  },

  'Marked bars are not lost while a section repeats': () => {
    const practice = new Practice(SONG);
    const bars = /** @type {const} */ ({ from: 16, to: 48, kind: 'bars' });
    practice.repeat(bars);
    practice.touchSection(70);
    assert.deepEqual(practice.resting, bars);
    practice.touchBars();
    assert.deepEqual(practice.loop, bars);
    assert.equal(practice.resting, null);
  },

  'A tap turns marked bars off and on': () => {
    const practice = new Practice(SONG);
    practice.repeat({ from: 16, to: 48, kind: 'bars' });
    practice.touchBars();
    assert.deepEqual([practice.loop, practice.resting?.from], [null, 16]);
    practice.touchBars();
    assert.equal(practice.loop?.from, 16);
  },

  'The tempo has a lower and an upper limit': () => {
    const practice = new Practice(SONG);
    practice.tempo = 1;
    assert.equal(shareOfTempo(practice.speed), 0);
    practice.tempo = 1000;
    assert.equal(shareOfTempo(practice.speed), 1);
  },

  'A slower tempo holds where the song itself is faster': () => {
    const practice = new Practice({ ...SONG, end: 1000 });
    practice.tempo = originalTempo(0) / 2;
    practice.place = 400;
    assert.ok(originalTempo(400) > originalTempo(0));
    assert.equal(practice.tempo, Math.round(originalTempo(400) / 2));
  },

  'It plays from the start of what repeats': () => {
    const practice = new Practice(SONG);
    practice.repeat({ from: 64, to: 128, kind: 'section' });
    practice.place = 90;
    practice.restart();
    assert.equal(practice.place, 64);
    assert.ok(practice.isPlaying);
  },
});
