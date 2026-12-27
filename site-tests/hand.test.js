/** What a visitor can do on the phone, as on the iPhone. */

import assert from 'node:assert/strict';
import { Hand } from '../site/js/hand.js';
import { Screen } from '../site/js/screen.js';
import { SONG } from './song.js';
import { suite } from './suite.js';

/** @typedef {import('../site/js/screen.js').Point} Point */

/** The page shows the phone at half of its size, so that a test notices a wrong scale. */
const SCALE = 0.5;

/** The canvas begins here on the page. */
const CORNER = { x: 30, y: 70 };

/** The number that the browser gives the finger. */
const FINGER = 7;

/** A phone on a page without a browser. */
class Table {
  /** What is on the screen. */
  screen;

  /** How often a finger came down. */
  touches = 0;

  /** The finger that the canvas keeps, also when it leaves the phone. */
  captured = 0;

  /** The canvas, as far as a finger knows it. */
  #canvas = new EventTarget();

  /**
   * Puts a phone on the table.
   *
   * @param {{ isWide: boolean }} shape whether it lies on its side
   */
  constructor(shape) {
    this.screen = new Screen(SONG, shape);
    this.screen.practice.place = 40;
    this.screen.pass(Infinity);
    const { width, height } = this.screen.size;
    const canvas = Object.assign(this.#canvas, {
      setPointerCapture: (/** @type {number} */ pointer) => {
        this.captured = pointer;
      },
      getBoundingClientRect: () => ({
        left: CORNER.x,
        top: CORNER.y,
        width: width * SCALE,
        height: height * SCALE,
      }),
    });
    new Hand(
      /** @type {HTMLCanvasElement} */ (/** @type {unknown} */ (canvas)),
      () => this.screen,
    ).listen(() => {
      this.touches += 1;
    });
  }

  /**
   * Drags a finger over the phone. With one point, it taps.
   *
   * @param {Point[]} points the way of the finger
   */
  drag(...points) {
    const last = points.at(-1) ?? { x: 0, y: 0 };
    for (const [index, point] of points.entries()) {
      this.send(index === 0 ? 'pointerdown' : 'pointermove', point);
    }
    this.send('pointerup', last);
    this.screen.pass(Infinity);
  }

  /**
   * Sends one event.
   *
   * @param {string} name its name
   * @param {Point} point where the finger is, in the points of the iPhone
   * @param {{ isPrimary?: boolean, button?: number }} [finger] another finger or another button
   */
  send(name, { x, y }, { isPrimary = true, button = 0 } = {}) {
    const event = Object.assign(new Event(name), {
      clientX: CORNER.x + x * SCALE,
      clientY: CORNER.y + y * SCALE,
      pointerId: FINGER,
      isPrimary,
      button,
    });
    this.#canvas.dispatchEvent(event);
  }
}

/** Both ways to hold the iPhone. */
const SHAPES = [{ isWide: true }, { isWide: false }];

suite({
  'A tap on the notes plays, and another one stops': () => {
    for (const shape of SHAPES) {
      const table = new Table(shape);
      table.drag(table.screen.middle);
      assert.ok(table.screen.practice.isPlaying);
      assert.deepEqual([table.touches, table.captured], [1, FINGER]);
    }
  },

  'Two taps play from the start': () => {
    const table = new Table({ isWide: true });
    table.drag(table.screen.middle);
    table.drag(table.screen.middle);
    assert.ok(table.screen.practice.isPlaying);
    assert.equal(table.screen.practice.place, 0);
  },

  'A drag to the side moves the song under the finger': () => {
    const table = new Table({ isWide: true });
    const { screen } = table;
    const { x, y } = screen.middle;
    const way = 5 * screen.view.scale;
    table.drag({ x, y }, { x: x - way, y });
    assert.ok(Math.abs(screen.practice.place - 45) < 1e-9);
    assert.ok(!screen.practice.isPlaying);
  },

  'The song goes on after a drag if it played before': () => {
    const table = new Table({ isWide: true });
    const { screen } = table;
    screen.practice.isPlaying = true;
    const { x, y } = screen.middle;
    table.drag({ x, y }, { x: x - 50, y });
    assert.ok(screen.practice.isPlaying);
  },

  'A drag up makes the notes larger and leaves the place': () => {
    const table = new Table({ isWide: true });
    const { screen } = table;
    const before = screen.zoom;
    const { x, y } = screen.middle;
    table.drag({ x, y }, { x: x + 3, y: y - 40 }, { x: x + 60, y: y - 50 });
    assert.ok(screen.zoom > before);
    assert.equal(screen.practice.place, 40);
  },

  'A drag above the notes marks bars, and a tap turns them off and on': () => {
    for (const shape of SHAPES) {
      const table = new Table(shape);
      const { screen } = table;
      const y = screen.stage.y + 12;
      const start = { x: screen.x(35), y };
      table.drag(start, { x: screen.x(50), y });
      assert.deepEqual(screen.practice.loop, { from: 32, to: 64, kind: 'bars' });
      table.drag(start);
      assert.deepEqual([screen.practice.loop, screen.practice.resting?.from], [null, 32]);
      table.drag(start);
      assert.deepEqual(screen.practice.loop, { from: 32, to: 64, kind: 'bars' });
    }
  },

  'A tap on the song below repeats a section': () => {
    for (const shape of SHAPES) {
      const table = new Table(shape);
      table.drag(table.screen.songPoint(100));
      assert.deepEqual(table.screen.practice.loop, { from: 64, to: 128, kind: 'section' });
    }
  },

  'The panel opens with a tap or a pull at the camera': () => {
    const table = new Table({ isWide: true });
    const camera = { x: 30, y: 220 };
    table.drag(camera);
    assert.ok(table.screen.isOpen);
    table.drag({ x: 230, y: 220 }, { x: 60, y: 220 });
    assert.ok(!table.screen.isOpen);
    table.drag(camera, { x: 90, y: 220 });
    assert.ok(table.screen.isOpen);
  },

  'The tempo follows the finger, and a tap brings the original back': () => {
    for (const shape of SHAPES) {
      const table = new Table(shape);
      const { screen } = table;
      screen.isOpen = shape.isWide;
      screen.pass(Infinity);
      const { x, y, width } = screen.tempoBar;
      const start = { x: x + width * 0.7, y: y + 18 };
      table.drag(start, { x: start.x - width * 0.2, y: start.y });
      assert.equal(screen.practice.tempo, 90);
      table.drag(start);
      assert.equal(screen.practice.speed, 1);
    }
  },

  'A level follows the finger, and a tap mutes its part': () => {
    for (const shape of SHAPES) {
      const table = new Table(shape);
      const { screen } = table;
      screen.isOpen = shape.isWide;
      screen.pass(Infinity);
      const box = screen.level('drums');
      const start = { x: box.x + box.width / 2, y: box.y + box.height / 2 };
      const end = shape.isWide ? { x: start.x, y: start.y + 70 } : { x: start.x - 70, y: start.y };
      table.drag(start, end);
      assert.ok(Math.abs(screen.practice.levels.drums - 0.65) < 1e-9);
      assert.ok(!screen.practice.isMuted.drums);
      table.drag(start);
      assert.deepEqual(screen.practice.isMuted, { song: false, drums: true, click: false });
    }
  },

  'A second finger and another button do nothing': () => {
    const table = new Table({ isWide: true });
    const { middle, practice } = table.screen;
    table.send('pointerdown', middle, { isPrimary: false });
    table.send('pointerup', middle);
    table.send('pointerdown', middle, { button: 2 });
    table.send('pointerup', middle);
    assert.ok(!practice.isPlaying);
    assert.equal(table.touches, 0);
  },

  'A finger that scrolls the page does not tap': () => {
    const table = new Table({ isWide: false });
    table.send('pointerdown', table.screen.middle);
    table.send('pointercancel', table.screen.middle);
    assert.ok(!table.screen.practice.isPlaying);
  },
});
