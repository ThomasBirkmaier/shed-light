/** What a visitor can do on the phone, as on the iPhone. */

import { Hand } from '../site/js/hand.js';
import { Screen } from '../site/js/screen.js';
import { SONG } from './song.js';
import { assert, suite } from './suite.js';

/** @typedef {import('../site/js/screen.js').Point} Point */

/**
 * What the browser tells of a finger.
 *
 * @typedef {object} Finger
 * @property {number} [pointerId] its number
 * @property {string} [pointerType] whether it is a finger or a mouse
 * @property {boolean} [isPrimary] whether it is the first one
 * @property {number} [button] the button of a mouse
 */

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

  /** How often a finger did something. */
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
      () => {
        this.touches += 1;
      },
    ).listen();
  }

  /**
   * Drags a finger over the phone. With one point, it taps.
   *
   * @param {Point[]} points the way of the finger
   */
  drag(...points) {
    this.move('mouse', ...points);
    this.send('pointerup', points.at(-1) ?? { x: 0, y: 0 });
    this.screen.pass(Infinity);
  }

  /**
   * Moves a finger over the phone and leaves it there.
   *
   * @param {string} pointerType what the browser calls it
   * @param {Point[]} points its way
   */
  move(pointerType, ...points) {
    for (const [index, point] of points.entries()) {
      this.send(index === 0 ? 'pointerdown' : 'pointermove', point, { pointerType });
    }
  }

  /**
   * Whether the page scrolls when a finger comes down at a point.
   *
   * @param {Point} point where the finger is, in the points of the iPhone
   * @returns {boolean} false if the phone keeps the finger for itself
   */
  scrolls({ x, y }) {
    const touch = { clientX: CORNER.x + x * SCALE, clientY: CORNER.y + y * SCALE };
    const event = Object.assign(new Event('touchstart', { cancelable: true }), {
      touches: [touch],
    });
    return this.#canvas.dispatchEvent(event);
  }

  /**
   * Sends one event.
   *
   * @param {string} name its name
   * @param {Point} point where the finger is, in the points of the iPhone
   * @param {Finger} [finger] another finger or another button
   */
  send(name, { x, y }, finger = {}) {
    const event = Object.assign(new Event(name), {
      clientX: CORNER.x + x * SCALE,
      clientY: CORNER.y + y * SCALE,
      pointerId: FINGER,
      pointerType: 'mouse',
      isPrimary: true,
      button: 0,
      ...finger,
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
      assert.deepEqual([screen.practice.loop, screen.practice.resting[0]?.from], [null, 32]);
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

  'A second finger leaves the drag of the first one alone': () => {
    const table = new Table({ isWide: false });
    const { screen } = table;
    const { x, y } = screen.middle;
    const second = { pointerId: FINGER + 1, isPrimary: false };
    table.move('touch', { x, y }, { x: x - 20, y });
    const { place } = screen.practice;
    table.send('pointerdown', { x: x + 180, y }, second);
    table.send('pointermove', { x: x + 181, y }, second);
    table.send('pointerup', { x: x + 181, y }, second);
    assert.equal(screen.practice.place, place);
    table.send('pointermove', { x: x - 20 - 5 * screen.view.scale, y });
    assert.ok(Math.abs(screen.practice.place - place - 5) < 1e-9);
  },

  'A finger that scrolls the page does nothing else': () => {
    const table = new Table({ isWide: false });
    const { screen } = table;
    const { zoom, stage, middle } = screen;
    screen.practice.mark({ from: 32, to: 64 });
    for (const start of [middle, { x: screen.x(40), y: stage.y + 12 }]) {
      for (const end of [
        { x: start.x + 6, y: start.y - 200 },
        { x: start.x + 90, y: start.y - 200 },
      ]) {
        const { x, y } = { x: start.x + (end.x - start.x) / 10, y: start.y - 20 };
        table.move('touch', start, { x, y }, end);
        table.send('pointercancel', end);
      }
    }
    assert.equal(table.touches, 0);
    assert.equal(screen.zoom, zoom);
    assert.deepEqual(screen.practice.loop, { from: 32, to: 64, kind: 'bars' });
    assert.ok(!screen.practice.isPlaying);
  },

  'Only the levels in the open panel keep a finger that goes up or down': () => {
    const table = new Table({ isWide: true });
    const { screen } = table;
    screen.isOpen = true;
    screen.pass(Infinity);
    const box = screen.level('song');
    const start = { x: box.x + box.width / 2, y: box.y + box.height / 2 };
    assert.ok(!table.scrolls(start));
    assert.ok(table.scrolls(screen.middle));
    table.move('touch', start, { x: start.x, y: start.y + 70 });
    assert.ok(Math.abs(screen.practice.levels.song - 0.55) < 1e-9);
    screen.isOpen = false;
    assert.ok(table.scrolls(start));
  },

  'The signs that lead to other pages of the app do nothing here': () => {
    for (const shape of SHAPES) {
      const table = new Table(shape);
      const { screen } = table;
      screen.isOpen = shape.isWide;
      screen.practice.mark({ from: 32, to: 64 });
      screen.pass(Infinity);
      for (const { x, y, width, height } of [screen.back, screen.metronome]) {
        table.drag({ x: x + width / 2, y: y + height / 2 });
      }
      assert.equal(screen.practice.speed, 1);
      assert.deepEqual(screen.practice.loop, { from: 32, to: 64, kind: 'bars' });
    }
  },
});
