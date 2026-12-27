/** What of the song the view shows: it glides to another place and never jumps. */

import { mix } from './numbers.js';

/** @typedef {import('./practice.js').Practice} Practice */
/** @typedef {import('./practice.js').Range} Range */

/**
 * How large the notes are. Every size is in points for a sixteenth.
 *
 * @typedef {object} Zoom
 * @property {number} scale the size while the song flows
 * @property {number} least the smallest size
 * @property {number} widest the largest size
 * @property {number} beat where the stick stands while the song flows, as a share of the width
 */

/**
 * The part of the song in view.
 *
 * @typedef {object} View
 * @property {number} left the first place in view
 * @property {number} scale points for a sixteenth
 */

/** How long the view takes to go to another place, in seconds. */
const GLIDE = 0.32;

/** A place further away than this many sixteenths is a jump and not the flow of the song. */
const JUMP = 6;

/** Follows the song, and goes to bars that repeat. */
export class Camera {
  /** @type {Zoom} */
  zoom;

  /** @type {Range | null} */
  #window = null;

  /** @type {Range | null} */
  #start = null;

  #elapsed = GLIDE;

  #key = '';

  /**
   * Makes a camera that has seen nothing yet.
   *
   * @param {Zoom} zoom how large the notes are
   */
  constructor(zoom) {
    this.zoom = zoom;
  }

  /**
   * Lets time go by.
   *
   * @param {Practice} practice what plays
   * @param {number} width the width of the notes, in points
   * @param {number} seconds how much time went by; Infinity shows the place at once
   * @returns {View} what to show now
   */
  follow(practice, width, seconds) {
    const { loop } = practice;
    const target = this.#target(practice, width);
    const key = loop === null ? 'song' : `${loop.kind} ${loop.from} ${loop.to}`;
    // The song flows on; what jumps is a new loop, or its start after its end.
    const last = this.#window;
    const hasJumped =
      last !== null && Math.abs(target.from - last.from) > JUMP && loop?.kind !== 'bars';
    if (last !== null && (key !== this.#key || (hasJumped && this.#elapsed >= GLIDE))) {
      this.#start = last;
      this.#elapsed = 0;
    }
    this.#key = key;
    this.#elapsed += seconds;
    const rest = Math.max(0, 1 - this.#elapsed / GLIDE) ** 3;
    if (rest === 0) {
      this.#start = null;
    }
    const start = this.#start ?? target;
    const from = mix(target.from, start.from, rest);
    const to = mix(target.to, start.to, rest);
    this.#window = { from, to };
    return { left: from, scale: width / (to - from) };
  }

  /**
   * Where the camera wants to be.
   *
   * @param {Practice} practice what plays
   * @param {number} width the width of the notes, in points
   * @returns {Range} the part of the song that it wants to show
   */
  #target({ loop, place }, width) {
    if (loop?.kind === 'bars') {
      const length = Math.max((loop.to - loop.from) * 1.02 + 8, width / this.zoom.widest);
      const middle = (loop.from + loop.to) / 2;
      return { from: middle - length / 2, to: middle + length / 2 };
    }
    const length = width / this.zoom.scale;
    const from = place - length * this.zoom.beat;
    return { from, to: from + length };
  }
}
