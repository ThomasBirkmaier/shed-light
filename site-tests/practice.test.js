/** What repeats, how fast the song plays and where it is. */

import { Practice, originalTempo, shareOfTempo } from '../site/js/practice.js';
import { SONG } from './song.js';
import { assert, suite } from './suite.js';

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
    practice.mark({ from: 16, to: 48 });
    assert.equal(practice.place, 16);
    practice.isPlaying = true;
    // Two bars have eight quarters; one more follows in the next round.
    practice.pass((9 * 60) / practice.tempo);
    assert.ok(Math.abs(practice.place - 20) < 1e-9);
  },

  'Outside of the song, the nearest bar counts': () => {
    const practice = new Practice(SONG);
    assert.deepEqual(practice.bar(-3), SONG.bars[0]);
    assert.deepEqual(practice.bar(128), SONG.bars[7]);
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

  'Music that is in the section already goes on without a jump': () => {
    const practice = new Practice(SONG);
    practice.mark({ from: 16, to: 48 });
    practice.isPlaying = true;
    practice.place = 40;
    practice.touchSection(0);
    assert.equal(practice.place, 40);
    practice.touchSection(100);
    assert.equal(practice.place, 64);
  },

  'Marked bars wait at their start while the song stands still': () => {
    const practice = new Practice(SONG);
    practice.place = 40;
    practice.mark({ from: 16, to: 48 });
    assert.equal(practice.place, 16);
  },

  'A tap above the notes goes to a bar if nothing can repeat': () => {
    const practice = new Practice(SONG);
    practice.touchBars(70);
    assert.deepEqual([practice.place, practice.loop], [64, null]);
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
    practice.touchSection(64);
    practice.place = 90;
    practice.restart();
    assert.equal(practice.place, 64);
    assert.ok(practice.isPlaying);
  },
});
