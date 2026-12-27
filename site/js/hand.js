/** Lets a visitor use the app on the page with a finger or a mouse, as on the iPhone. */

import { PARTS } from './practice.js';

/** @typedef {import('./app.js').Screen} Screen */
/** @typedef {import('./app.js').Point} Point */
/** @typedef {import('./app.js').Box} Box */
/** @typedef {{ move?: (point: Point) => void, end?: (hasMoved: boolean) => void }} Grip What a finger does until it leaves. */

/** A finger that moves less than this only taps, in points. */
const TAP = 8;
/** The way from silence to the full level, in points. */
const LEVEL = 280;
const AROUND = 8;
/** Two taps within this time are one double tap, in milliseconds. */
const TWICE = 350;
/** The way that makes the notes 2.7 times as wide, in points. */
const ZOOM = 220;

/** @param {Box} box @param {Point} point @param {number} [more] */
const holds = ({ x, y, width, height }, point, more = AROUND) =>
  point.x > x - more && point.x < x + width + more && point.y > y - more && point.y < y + height + more;

/** A finger or a mouse on the phone. */
export class Hand {
  /** @type {Grip | null} */ #grip = null;
  /** @type {Point} */ #start = { x: 0, y: 0 };
  #hasMoved = false;
  #lastTap = -Infinity;

  /** @param {HTMLCanvasElement} canvas @param {() => Screen} screen @param {() => void} begin is called with every touch */
  constructor(canvas, screen, begin) {
    /** @param {PointerEvent} event @returns {Point} */
    const point = ({ clientX, clientY }) => {
      const box = canvas.getBoundingClientRect();
      const scale = screen().size.width / box.width;
      return { x: (clientX - box.left) * scale, y: (clientY - box.top) * scale };
    };
    canvas.addEventListener('pointerdown', (event) => {
      if (!event.isPrimary || event.button !== 0) return;
      begin();
      canvas.setPointerCapture(event.pointerId);
      this.#start = point(event);
      this.#hasMoved = false;
      this.#grip = this.#take(screen(), this.#start);
    });
    canvas.addEventListener('pointermove', (event) => {
      if (!this.#grip) return;
      const now = point(event);
      this.#hasMoved ||= Math.hypot(now.x - this.#start.x, now.y - this.#start.y) > TAP;
      if (this.#hasMoved) this.#grip.move?.(now);
    });
    const leave = () => {
      this.#grip?.end?.(this.#hasMoved);
      this.#grip = null;
    };
    canvas.addEventListener('pointerup', leave);
    canvas.addEventListener('pointercancel', () => {
      this.#hasMoved = true;
      leave();
    });
  }

  /** @param {Screen} screen @param {Point} start @returns {Grip} what the finger does from here on */
  #take(screen, start) {
    const { practice, stage, song } = screen;
    if (screen.isWide && start.x < stage.x) return this.#takePanel(screen, start);
    if (start.y > song.y + song.height) return this.#takeControl(screen, start);
    if (start.y > song.y) {
      return {
        end: (hasMoved) => {
          if (!hasMoved) practice.touchSection(screen.songPlace(start.x));
        },
      };
    }
    return start.y < stage.y + 32 ? this.#mark(screen, start) : this.#slide(screen, start);
  }

  /** The panel behind the camera. @param {Screen} screen @param {Point} start @returns {Grip} */
  #takePanel(screen, start) {
    if (screen.isOpen && start.x > 50 && start.x < 216) return this.#takeControl(screen, start);
    const wasOpen = screen.isOpen;
    return {
      move: ({ x }) => {
        if (Math.abs(x - start.x) > 24) screen.isOpen = x > start.x;
      },
      end: (hasMoved) => {
        if (!hasMoved) screen.isOpen = !wasOpen;
      },
    };
  }

  /** The tempo and the levels. @param {Screen} screen @param {Point} start @returns {Grip} */
  #takeControl(screen, start) {
    const { practice, tempoBar } = screen;
    const part = PARTS.find((name) => holds(screen.level(name), start));
    if (part) {
      const level = practice.levels[part];
      return {
        move: ({ x, y }) => {
          screen.held = part;
          const way = screen.isWide ? start.y - y : x - start.x;
          practice.levels[part] = Math.min(Math.max(level + way / LEVEL, 0), 1);
        },
        end: (hasMoved) => {
          screen.held = null;
          if (!hasMoved) practice.isMuted[part] = !practice.isMuted[part];
        },
      };
    }
    const { tempo, speed } = practice;
    const original = practice.original(practice.place);
    return {
      move: ({ x }) => {
        screen.held = 'tempo';
        practice.tempo = Math.round((tempo + ((x - start.x) / tempoBar.width) * original * 0.9) / 5) * 5;
      },
      end: (hasMoved) => {
        screen.held = null;
        if (!hasMoved) practice.speed = speed === 1 ? 80 / 112 : 1;
      },
    };
  }

  /** Bars that repeat. @param {Screen} screen @param {Point} start @returns {Grip} */
  #mark(screen, start) {
    const { practice } = screen;
    const first = practice.bar(screen.place(start.x));
    return {
      move: (point) => {
        const last = practice.bar(screen.place(point.x));
        screen.finger.point = point;
        screen.marking = { from: Math.min(first[0], last[0]), to: Math.max(first[1], last[1]) };
      },
      end: (hasMoved) => {
        const bars = screen.marking;
        screen.marking = null;
        if (hasMoved && bars) practice.repeat({ ...bars, kind: 'bars' });
        else practice.touchBars();
      },
    };
  }

  /** The song under the finger: sideways to another place, up and down for the zoom. A tap plays and stops. @param {Screen} screen @param {Point} start @returns {Grip} */
  #slide(screen, start) {
    const { practice } = screen;
    const wasPlaying = practice.isPlaying;
    const zoom = screen.zoom;
    let { x } = start;
    let isZoom = false;
    let hasBegun = false;
    return {
      move: (point) => {
        if (!hasBegun) {
          isZoom = Math.abs(point.y - start.y) > Math.abs(point.x - start.x);
          hasBegun = true;
        }
        if (isZoom) {
          screen.zoom = zoom * Math.exp((start.y - point.y) / ZOOM);
          return;
        }
        practice.isPlaying = false;
        const way = (point.x - x) / screen.scale;
        const { from, to } = practice.loop ?? { from: 0, to: practice.song.end };
        const next = practice.place + (practice.loop?.kind === 'bars' ? way : -way);
        practice.place = Math.min(Math.max(next, from), to - 0.01);
        ({ x } = point);
      },
      end: (hasMoved) => {
        if (hasMoved) {
          practice.isPlaying = wasPlaying;
          return;
        }
        const now = performance.now();
        if (now - this.#lastTap < TWICE) practice.restart();
        else practice.isPlaying = !wasPlaying;
        this.#lastTap = now;
      },
    };
  }
}
