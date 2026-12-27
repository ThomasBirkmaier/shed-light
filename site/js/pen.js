/** Draws the simple things of which the screen consists: boxes, lines and words. */

import { FONT } from './sheet.js';

/** @typedef {import('./screen.js').Point} Point */
/** @typedef {import('./screen.js').Box} Box */
/** @typedef {'light' | 'dark'} Look */

/**
 * The colors of a look, by what they are for.
 *
 * @typedef {object} Colors
 * @property {string} ground the ground of the notes
 * @property {string} ink what counts most
 * @property {string} muted what counts less
 * @property {string} faint the way of a control
 * @property {string} rim the edge of a button
 * @property {string} red a part that is silent
 * @property {string} hairline the thin line above the notes
 * @property {string} song the ground of the song below the notes, as numbers of red, green and blue
 * @property {string} loop the ground of what repeats there
 * @property {string} touch the finger, as numbers of red, green and blue
 */

/**
 * How words look.
 *
 * @typedef {object} Words
 * @property {string} color their color
 * @property {number} size the size of their letters, in points
 * @property {number} [weight] how bold they are
 * @property {number} [opacity] how much of them shows, from 0 to 1
 * @property {number} [spacing] more or less space between the letters, in points
 * @property {CanvasTextAlign} [align] which end stands at the point
 */

/**
 * How a line looks.
 *
 * @typedef {object} Stroke
 * @property {string} color its color
 * @property {number} width its width, in points
 * @property {number} [opacity] how much of it shows, from 0 to 1
 */

/**
 * The colors of the app.
 *
 * @type {Record<Look, Colors>}
 */
export const COLORS = {
  light: {
    ground: '#F8F8F8',
    ink: '#111111',
    muted: '#6D6D6D',
    faint: '#A9A9A9',
    rim: '#9B9B9B',
    red: '#D6322C',
    hairline: '#DADADA',
    song: '238,238,238',
    loop: '#FFFFFF',
    touch: '17,17,17',
  },
  dark: {
    ground: '#060606',
    ink: '#F3F3F3',
    muted: '#939393',
    faint: '#5E5E5E',
    rim: '#6A6A6A',
    red: '#FF5A52',
    hairline: '#2C2C2C',
    song: '20,20,20',
    loop: '#1D1D1D',
    touch: '243,243,243',
  },
};

/** Draws on a canvas, in the points of the screen. */
export class Pen {
  /** The canvas. */
  context;

  /** The colors of the look. */
  colors;

  /**
   * Takes a canvas.
   *
   * @param {CanvasRenderingContext2D} context the canvas
   * @param {Colors} colors the colors of the look
   */
  constructor(context, colors) {
    this.context = context;
    this.colors = colors;
  }

  /**
   * Fills a rectangle.
   *
   * @param {Box} box where it is
   * @param {string | CanvasGradient} color its color
   * @param {number} [opacity] how much of it shows, from 0 to 1
   */
  box({ x, y, width, height }, color, opacity = 1) {
    this.context.globalAlpha = opacity;
    this.context.fillStyle = color;
    this.context.fillRect(x, y, width, height);
  }

  /**
   * Fills a rectangle with round corners.
   *
   * @param {Box & { radius: number }} box where it is, and how round
   * @param {string} color its color
   * @param {number} [opacity] how much of it shows, from 0 to 1
   */
  pill({ x, y, width, height, radius }, color, opacity = 1) {
    this.context.globalAlpha = opacity;
    this.context.fillStyle = color;
    this.context.beginPath();
    this.context.roundRect(x, y, width, height, radius);
    this.context.fill();
  }

  /**
   * Draws the edge of a rectangle with round corners.
   *
   * @param {Box & { radius: number }} box where it is, and how round
   * @param {Stroke} stroke how the line looks
   */
  rim({ x, y, width, height, radius }, stroke) {
    this.#use(stroke);
    this.context.beginPath();
    this.context.roundRect(x, y, width, height, radius);
    this.context.stroke();
  }

  /**
   * Draws lines through points, with round ends.
   *
   * @param {readonly (readonly [x: number, y: number])[][]} ways the points of each line
   * @param {Stroke} stroke how the lines look
   */
  ways(ways, stroke) {
    this.#use(stroke);
    this.context.lineCap = 'round';
    this.context.lineJoin = 'round';
    this.context.beginPath();
    for (const [first, ...others] of ways) {
      if (first !== undefined) {
        this.context.moveTo(...first);
      }
      for (const point of others) {
        this.context.lineTo(...point);
      }
    }
    this.context.stroke();
  }

  /**
   * Writes words.
   *
   * @param {string} text the words
   * @param {Point} point where they stand, on their base line
   * @param {Words} words how they look
   * @returns {number} their width
   */
  write(text, { x, y }, { color, size, weight = 400, opacity = 1, spacing = 0, align = 'left' }) {
    const { context } = this;
    context.globalAlpha = opacity;
    context.fillStyle = color;
    context.font = `${weight} ${size}px ${FONT}`;
    context.letterSpacing = `${spacing}px`;
    context.textAlign = align;
    context.textBaseline = 'alphabetic';
    context.fillText(text, x, y);
    const { width } = context.measureText(text);
    context.letterSpacing = '0px';
    return width;
  }

  /**
   * Measures words.
   *
   * @param {string} text the words
   * @param {Pick<Words, 'size' | 'weight' | 'spacing'>} words how they look
   * @returns {number} their width
   */
  measure(text, { size, weight = 400, spacing = 0 }) {
    this.context.font = `${weight} ${size}px ${FONT}`;
    this.context.letterSpacing = `${spacing}px`;
    const { width } = this.context.measureText(text);
    this.context.letterSpacing = '0px';
    return width;
  }

  /**
   * Draws only within a rectangle.
   *
   * @param {Box} box the rectangle
   * @param {Point} origin where the drawing has its zero point
   * @param {() => void} draw draws
   */
  within({ x, y, width, height }, origin, draw) {
    if (width <= 0) {
      return;
    }
    this.context.save();
    this.context.beginPath();
    this.context.rect(x, y, width, height);
    this.context.clip();
    this.context.translate(origin.x, origin.y);
    draw();
    this.context.restore();
  }

  /**
   * Marks a part of the song with a strong line, as for what repeats.
   *
   * @param {{ from: number, to: number, y: number }} line its ends, and its distance from the top
   * @param {number} [opacity] how much of it shows, from 0 to 1
   */
  mark({ from, to, y }, opacity = 1) {
    const width = Math.max(3, to - from);
    this.pill({ x: from, y: y - 1.5, width, height: 3, radius: 1.5 }, this.colors.ink, opacity);
  }

  /**
   * Draws the stick that stands at what plays.
   *
   * @param {{ x: number, top: number, bottom: number }} stick its place and its ends
   */
  stick({ x, top, bottom }) {
    const { context, colors } = this;
    const tip = top + 4.2;
    this.box({ x: x - 1, y: tip, width: 2, height: bottom - tip }, colors.ink);
    context.beginPath();
    context.ellipse(x, tip, 2.7, 4.2, 0, 0, 2 * Math.PI);
    context.fill();
  }

  /**
   * Gets ready for a line.
   *
   * @param {Stroke} stroke how it looks
   */
  #use({ color, width, opacity = 1 }) {
    this.context.globalAlpha = opacity;
    this.context.strokeStyle = color;
    this.context.lineWidth = width;
  }
}
