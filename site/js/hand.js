/** Lets a visitor use the app on the page with a finger or a mouse, as on the iPhone. */

import { clamp } from './numbers.js';
import { PARTS, originalTempo } from './practice.js';

/** @typedef {import('./practice.js').Part} Part */
/** @typedef {import('./screen.js').Box} Box */
/** @typedef {import('./screen.js').Point} Point */
/** @typedef {import('./screen.js').Screen} Screen */

/**
 * What a finger does from its first touch until it leaves.
 *
 * @typedef {object} Grip
 * @property {(point: Point) => void} [move] is called while the finger moves
 * @property {(hasMoved: boolean) => void} end is called when it leaves; without a move, it was a tap
 */

/** A finger that moves less than this only taps, in points. */
const TAP = 8;

/** A finger can miss a control by this much, in points. */
const AROUND = 8;

/** The way from silence to the full level, in points. */
const LEVEL = 280;

/** Two taps within this time are one double tap, in milliseconds. */
const TWICE = 350;

/** The way that makes the notes 2.7 times as wide, in points. */
const ZOOM = 220;

/** The way that opens or closes the panel, in points. */
const PANEL = 24;

/** The tempo goes in steps of this size. */
const TEMPO_STEP = 5;

/** A tap on the tempo takes this share of the original, or brings the original back. */
const SLOWER = 80 / 112;

/**
 * Whether a finger is on a control.
 *
 * @param {Box} box the control
 * @param {Point} point the finger
 * @returns {boolean} true if the finger is on it or close to it
 */
function isOn({ x, y, width, height }, point) {
  return (
    point.x > x - AROUND &&
    point.x < x + width + AROUND &&
    point.y > y - AROUND &&
    point.y < y + height + AROUND
  );
}

/**
 * The level under a finger.
 *
 * @param {Screen} screen what is on the screen
 * @param {Point} point the finger
 * @returns {Part | undefined} the part of the sound, or nothing
 */
function levelAt(screen, point) {
  return PARTS.find((part) => isOn(screen.level(part), point));
}

/**
 * Pulls out the panel behind the camera, or pushes it back.
 *
 * @param {Screen} screen what is on the screen
 * @param {Point} start the first touch
 * @returns {Grip} what the finger does
 */
function holdPanel(screen, start) {
  const wasOpen = screen.isOpen;
  return {
    move: ({ x }) => {
      if (Math.abs(x - start.x) > PANEL) {
        screen.isOpen = x > start.x;
      }
    },
    end: (hasMoved) => {
      if (!hasMoved) {
        screen.isOpen = !wasOpen;
      }
    },
  };
}

/**
 * Pulls a level. A tap silences its part, or brings it back.
 *
 * @param {Screen} screen what is on the screen
 * @param {Point} start the first touch
 * @param {Part} part the part of the sound
 * @returns {Grip} what the finger does
 */
function holdLevel(screen, start, part) {
  const { levels, isMuted } = screen.practice;
  const level = levels[part];
  return {
    move: ({ x, y }) => {
      screen.held = part;
      const way = screen.isWide ? start.y - y : x - start.x;
      levels[part] = clamp(level + way / LEVEL, 0, 1);
    },
    end: (hasMoved) => {
      screen.held = null;
      if (!hasMoved) {
        isMuted[part] = !isMuted[part];
      }
    },
  };
}

/**
 * Pulls the tempo. A tap brings the original back.
 *
 * @param {Screen} screen what is on the screen
 * @param {Point} start the first touch
 * @returns {Grip} what the finger does
 */
function holdTempo(screen, start) {
  const { practice, tempoBar } = screen;
  const { tempo, speed } = practice;
  const all = originalTempo(practice.place) * 0.9;
  return {
    move: ({ x }) => {
      screen.held = 'tempo';
      const wanted = tempo + ((x - start.x) / tempoBar.width) * all;
      practice.tempo = Math.round(wanted / TEMPO_STEP) * TEMPO_STEP;
    },
    end: (hasMoved) => {
      screen.held = null;
      if (!hasMoved) {
        practice.speed = speed === 1 ? SLOWER : 1;
      }
    },
  };
}

/**
 * Takes the control under the finger.
 *
 * @param {Screen} screen what is on the screen
 * @param {Point} start the first touch
 * @returns {Grip} what the finger does
 */
function holdControl(screen, start) {
  const part = levelAt(screen, start);
  if (part !== undefined) {
    return holdLevel(screen, start, part);
  }
  return isOn(screen.metronome, start) ? holdSign() : holdTempo(screen, start);
}

/**
 * Taps a section below the notes.
 *
 * @param {Screen} screen what is on the screen
 * @param {Point} start the first touch
 * @returns {Grip} what the finger does
 */
function holdSong(screen, start) {
  return {
    end: (hasMoved) => {
      if (!hasMoved) {
        screen.practice.touchSection(screen.songPlace(start.x));
      }
    },
  };
}

/**
 * Marks bars above the notes, which then repeat. A tap turns them off, or on again.
 *
 * @param {Screen} screen what is on the screen
 * @param {Point} start the first touch
 * @returns {Grip} what the finger does
 */
function holdBars(screen, start) {
  const { practice } = screen;
  const [from, to] = practice.bar(screen.place(start.x));
  return {
    move: (point) => {
      const [otherFrom, otherTo] = practice.bar(screen.place(point.x));
      screen.finger.point = point;
      screen.marking = { from: Math.min(from, otherFrom), to: Math.max(to, otherTo) };
    },
    end: (hasMoved) => {
      const bars = screen.marking;
      screen.marking = null;
      if (bars) {
        practice.mark(bars);
      } else if (!hasMoved) {
        practice.touchBars(screen.place(start.x));
      }
    },
  };
}

/**
 * Touches a sign that leads to another page of the app. The phone here has only this one.
 *
 * @returns {Grip} what the finger does
 */
function holdSign() {
  return {
    end: () => {
      // It would leave the page that is on the screen.
    },
  };
}

/**
 * Pulls the song to another place. While bars repeat, they stand still and the stick moves instead.
 *
 * @param {Screen} screen what is on the screen
 * @param {number} way how far the finger moved to the right, in points
 */
function pullSong({ practice, view }, way) {
  const { loop, place, song } = practice;
  const { from, to } = loop ?? { from: 0, to: song.end };
  const change = way / view.scale;
  const next = loop?.kind === 'bars' ? place + change : place - change;
  practice.place = clamp(next, from, to - 0.01);
}

/** A finger or a mouse on the phone. */
export class Hand {
  /** @type {HTMLCanvasElement} */
  #canvas;

  /** @type {() => Screen} */
  #screen;

  /** @type {() => void} */
  #begin;

  /**
   * The finger on the phone, with its first touch.
   *
   * @type {{ id: number, start: Point, isTouch: boolean } | null}
   */
  #finger = null;

  /**
   * What the finger does, once it is no scroll of the page.
   *
   * @type {Grip | null}
   */
  #grip = null;

  #lastTap = -Infinity;

  /**
   * Takes the canvas on which the app is drawn.
   *
   * @param {HTMLCanvasElement} canvas where the fingers are
   * @param {() => Screen} screen gives what is on the screen
   * @param {() => void} begin is called when a finger begins to do something
   */
  constructor(canvas, screen, begin) {
    this.#canvas = canvas;
    this.#screen = screen;
    this.#begin = begin;
  }

  /** Listens for touches. */
  listen() {
    const canvas = this.#canvas;
    canvas.addEventListener('pointerdown', (event) => {
      if (event.isPrimary && event.button === 0) {
        canvas.setPointerCapture(event.pointerId);
        const isTouch = event.pointerType === 'touch';
        this.#finger = { id: event.pointerId, start: this.#point(event), isTouch };
      }
    });
    canvas.addEventListener('pointermove', (event) => {
      if (event.pointerId === this.#finger?.id) {
        this.#move(this.#finger, this.#point(event));
      }
    });
    canvas.addEventListener('pointerup', (event) => {
      if (event.pointerId === this.#finger?.id) {
        this.#leave(this.#finger);
      }
    });
    canvas.addEventListener('pointercancel', (event) => {
      // The browser took the finger, for example to scroll the page: that was no tap.
      if (event.pointerId === this.#finger?.id) {
        this.#finger = null;
        this.#grip?.end(true);
        this.#grip = null;
      }
    });
    canvas.addEventListener(
      'touchstart',
      (event) => {
        const [touch] = event.touches;
        if (touch && this.#isOnTallLevel(this.#point(touch))) {
          event.preventDefault();
        }
      },
      { passive: false },
    );
  }

  /**
   * Whether a finger is on a level that goes up and down, where it must not scroll the page.
   *
   * @param {Point} point the finger
   * @returns {boolean} true if it is on one
   */
  #isOnTallLevel(point) {
    const screen = this.#screen();
    return screen.isWide && screen.isOpen && levelAt(screen, point) !== undefined;
  }

  /**
   * Where a finger is on the screen of the app.
   *
   * @param {{ clientX: number, clientY: number }} finger the finger on the page
   * @returns {Point} its place, in the points of the iPhone
   */
  #point({ clientX, clientY }) {
    const box = this.#canvas.getBoundingClientRect();
    const { width, height } = this.#screen().size;
    return {
      x: ((clientX - box.left) * width) / box.width,
      y: ((clientY - box.top) * height) / box.height,
    };
  }

  /**
   * Moves the finger. One that goes up or down may be about to scroll the page, so it does nothing
   * before it has gone to the side, and further there than up or down.
   *
   * @param {{ start: Point, isTouch: boolean }} finger its first touch
   * @param {Point} point where it is now
   */
  #move({ start, isTouch }, point) {
    if (this.#grip === null) {
      const side = Math.abs(point.x - start.x);
      const upright = Math.abs(point.y - start.y);
      const canScroll = isTouch && !this.#isOnTallLevel(start);
      if (canScroll ? side <= Math.max(TAP, upright) : Math.hypot(side, upright) <= TAP) {
        return;
      }
      this.#begin();
      this.#grip = this.#hold(start);
    }
    this.#grip.move?.(point);
  }

  /**
   * Takes the finger away. Without a move, it was a tap.
   *
   * @param {{ start: Point }} finger its first touch
   */
  #leave({ start }) {
    if (this.#grip === null) {
      this.#begin();
      this.#hold(start).end(false);
    } else {
      this.#grip.end(true);
    }
    this.#grip = null;
    this.#finger = null;
  }

  /**
   * Finds out what the finger touches.
   *
   * @param {Point} start the first touch
   * @returns {Grip} what the finger does from here on
   */
  #hold(start) {
    const screen = this.#screen();
    const { stage, song } = screen;
    if (screen.isWide && start.x < stage.x) {
      const isInside = screen.isOpen && start.x > 50 && start.x < 216;
      return isInside ? holdControl(screen, start) : holdPanel(screen, start);
    }
    if (start.y > song.y + song.height) {
      return holdControl(screen, start);
    }
    if (start.y > song.y) {
      return holdSong(screen, start);
    }
    if (isOn(screen.back, start) || (!screen.isWide && start.y < stage.y)) {
      return holdSign();
    }
    if (start.y < stage.y + 32) {
      return holdBars(screen, start);
    }
    return this.#holdNotes(screen, start);
  }

  /**
   * Pulls the song sideways to another place, or up and down for the zoom. A tap plays and stops,
   * two taps play from the start.
   *
   * @param {Screen} screen what is on the screen
   * @param {Point} start the first touch
   * @returns {Grip} what the finger does
   */
  #holdNotes(screen, start) {
    const { practice, zoom } = screen;
    const wasPlaying = practice.isPlaying;
    let { x } = start;
    /** @type {boolean | null} */
    let isZoom = null;
    return {
      move: (point) => {
        // The first move decides, so that a finger never does both.
        isZoom ??= Math.abs(point.y - start.y) > Math.abs(point.x - start.x);
        if (isZoom) {
          screen.zoom = zoom * Math.exp((start.y - point.y) / ZOOM);
        } else {
          practice.isPlaying = false;
          pullSong(screen, point.x - x);
          ({ x } = point);
        }
      },
      end: (hasMoved) => {
        practice.isPlaying = hasMoved ? wasPlaying : !wasPlaying;
        if (!hasMoved) {
          const now = performance.now();
          if (now - this.#lastTap < TWICE) {
            practice.restart();
          }
          this.#lastTap = now;
        }
      },
    };
  }
}
