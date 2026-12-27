/**
 * Draws notes. The app itself drew them into `data/song.json`, once at each end of the zoom, as simple
 * marks such as a box or a line. In between, every number lies in between as well.
 */

import { mix } from './numbers.js';

/** The kinds of marks, by their number in the file. */
const KIND = { box: 0, ellipse: 1, ring: 2, frame: 3, shape: 4, outline: 6, wave: 7, label: 8 };

/** The letters of the system, as in the app. */
export const FONT =
  '-apple-system, BlinkMacSystemFont, "SF Pro Text", Inter, system-ui, sans-serif';

/** The color of a mark whose tint the file does not name. */
const UNKNOWN = '#808080';

/** No label is wider than this, in points. */
const LABEL_WIDTH = 120;

/** @typedef {[number, number, number, ...number[]]} Shape Its kind, tint and opacity, then its numbers. */

/** @typedef {[8, number, number, number, number, number, number, string]} Label The same with its text. */

/** @typedef {Shape | Label} Mark One mark. */

/**
 * The marks at one end of the zoom.
 *
 * @typedef {object} Drawing
 * @property {number} scale points for a sixteenth
 * @property {readonly Mark[]} marks what the app drew
 */

/**
 * How to draw the marks.
 *
 * @typedef {object} View
 * @property {number} scale points for a sixteenth
 * @property {readonly string[]} tints the colors, by their number in the file
 * @property {number} [left] where the part to draw begins, in points from the start of the song
 * @property {number} [right] where it ends
 * @property {number} [opacity] how much of the marks shows, from 0 to 1
 */

/**
 * One mark at a zoom: gives each of its numbers.
 *
 * @typedef {(index: number) => number} Numbers
 */

/**
 * A number of a mark.
 *
 * @param {Mark} mark what the app drew
 * @param {number} index where the number stands
 * @returns {number} the number, or 0 where there is none
 */
function number(mark, index) {
  const value = mark[index];
  return typeof value === 'number' ? value : 0;
}

/**
 * Where a mark begins and ends.
 *
 * @param {Mark} mark what the app drew
 * @returns {[from: number, to: number]} in points from the start of the song
 */
function reach(mark) {
  const [kind] = mark;
  if (kind === KIND.label) {
    return [number(mark, 3), number(mark, 3) + LABEL_WIDTH];
  }
  if (kind <= KIND.frame) {
    // A turned ellipse can be as wide as it is high.
    const more = kind === KIND.ellipse || kind === KIND.ring ? number(mark, 6) : 0;
    return [number(mark, 3) - more, number(mark, 3) + number(mark, 5) + more];
  }
  const last = kind === KIND.shape ? mark.length : mark.length - 1;
  let from = Infinity;
  let to = -Infinity;
  for (let index = 3; index < last; index += 2) {
    from = Math.min(from, number(mark, index));
    to = Math.max(to, number(mark, index));
  }
  return [from, to];
}

/**
 * Traces a box, with round corners at its start and at its end.
 *
 * @param {CanvasRenderingContext2D} context where to draw
 * @param {Numbers} at the numbers of the mark
 */
function traceBox(context, at) {
  const lead = Math.max(0, at(7));
  const end = Math.max(0, at(8));
  if (lead === 0 && end === 0) {
    context.rect(at(3), at(4), at(5), at(6));
  } else {
    context.roundRect(at(3), at(4), at(5), at(6), [lead, end, end, lead]);
  }
}

/**
 * Traces an ellipse that can be turned.
 *
 * @param {CanvasRenderingContext2D} context where to draw
 * @param {Numbers} at the numbers of the mark
 */
function traceEllipse(context, at) {
  const width = at(5) / 2;
  const height = at(6) / 2;
  context.ellipse(at(3) + width, at(4) + height, width, height, at(7), 0, 2 * Math.PI);
}

/**
 * Traces a way through points, straight or as a wave.
 *
 * @param {CanvasRenderingContext2D} context where to draw
 * @param {Numbers} at the numbers of the mark
 * @param {Mark} mark what the app drew
 */
function traceWay(context, at, mark) {
  const [kind] = mark;
  const last = kind === KIND.shape ? mark.length : mark.length - 1;
  context.moveTo(at(3), at(4));
  for (let index = 5; index < last; index += 2) {
    if (kind === KIND.wave) {
      const middle = (at(index - 2) + at(index)) / 2;
      context.bezierCurveTo(middle, at(index - 1), middle, at(index + 1), at(index), at(index + 1));
    } else {
      context.lineTo(at(index), at(index + 1));
    }
  }
  if (kind === KIND.shape || kind === KIND.outline) {
    context.closePath();
  }
}

/**
 * Draws one mark.
 *
 * @param {CanvasRenderingContext2D} context where to draw, with its color and opacity set
 * @param {Numbers} at the numbers of the mark
 * @param {Mark} mark what the app drew
 */
function drawMark(context, at, mark) {
  const [kind] = mark;
  if (kind === KIND.label) {
    context.font = `${at(6)} ${at(5)}px ${FONT}`;
    context.textBaseline = 'alphabetic';
    context.textAlign = 'left';
    context.fillText(String(mark[7]), at(3), at(4));
    return;
  }
  context.beginPath();
  if (kind === KIND.box || kind === KIND.frame) {
    traceBox(context, at);
  } else if (kind === KIND.ellipse || kind === KIND.ring) {
    traceEllipse(context, at);
  } else {
    traceWay(context, at, mark);
  }
  if (kind === KIND.box || kind === KIND.ellipse || kind === KIND.shape) {
    context.fill();
    return;
  }
  context.lineWidth = at(mark.length - 1);
  context.lineCap = 'round';
  context.lineJoin = 'round';
  context.stroke();
}

/** Marks that can be drawn at every zoom between two. */
export class Sheet {
  /** @type {Drawing} */
  #far;

  /** @type {Drawing} */
  #near;

  /** @type {(readonly [from: number, to: number])[]} */
  #farReaches;

  /** @type {(readonly [from: number, to: number])[]} */
  #nearReaches;

  /**
   * Takes the marks at both ends of the zoom, in the same order.
   *
   * @param {Drawing} far the marks at their smallest
   * @param {Drawing} [near] the marks at their largest; without them, the size is fixed
   */
  constructor(far, near = far) {
    this.#far = far;
    this.#near = near;
    this.#farReaches = far.marks.map(reach);
    this.#nearReaches = near.marks.map(reach);
  }

  /**
   * Draws the marks that are in view.
   *
   * @param {CanvasRenderingContext2D} context where to draw
   * @param {View} view how to draw them
   */
  draw(context, { scale, tints, left = -Infinity, right = Infinity, opacity = 1 }) {
    const width = this.#near.scale - this.#far.scale;
    const share = width === 0 ? 0 : (scale - this.#far.scale) / width;
    for (const [index, far] of this.#far.marks.entries()) {
      if (this.#isInView(index, share, { left, right })) {
        const near = this.#near.marks[index] ?? far;
        const color = tints[far[1]] ?? UNKNOWN;
        context.globalAlpha = mix(far[2], near[2], share) * opacity;
        context.fillStyle = color;
        context.strokeStyle = color;
        drawMark(context, (place) => mix(number(far, place), number(near, place), share), far);
      }
    }
  }

  /**
   * Whether a mark lies in a part of the drawing.
   *
   * @param {number} index the place of the mark
   * @param {number} share where the zoom lies between both ends, from 0 to 1
   * @param {{ left: number, right: number }} part its edges, in points
   * @returns {boolean} true if any of the mark is in it
   */
  #isInView(index, share, { left, right }) {
    const far = this.#farReaches[index] ?? [0, 0];
    const near = this.#nearReaches[index] ?? far;
    return mix(far[1], near[1], share) >= left && mix(far[0], near[0], share) <= right;
  }
}
