/** Draws the practice screen of the app on a canvas. */

import { drawBelow, drawIsland } from './controls.js';
import { Notes } from './notes.js';
import { mix } from './numbers.js';
import { COLORS, Pen } from './pen.js';
import { SONG } from './screen.js';

/** @typedef {import('./notes.js').Score} Score */
/** @typedef {import('./pen.js').Look} Look */
/** @typedef {import('./screen.js').Screen} Screen */

/** The name of the song in the app. */
const TITLE = 'Shed Warm-Up';

/**
 * Draws the ground of the song below the notes, which fades out above and below.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawSongGround(pen, { song, size, isWide }) {
  const { context, colors } = pen;
  const top = song.y - 14;
  const height = SONG.height + (isWide ? 42 : 28);
  const fill = context.createLinearGradient(0, top, 0, top + height);
  const steps = 8;
  for (let step = 0; step <= steps; step += 1) {
    const share = step / steps;
    const color = `rgba(${colors.song},${(1 - Math.cos(Math.PI * share)) / 2})`;
    fill.addColorStop((share * 33) / height, color);
    fill.addColorStop(1 - (share * 42) / height, color);
  }
  pen.box({ x: 0, y: top, width: size.width, height }, fill);
}

/**
 * Draws the way back to the library, and the name of the song where there is room.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawBack(pen, { stage, isWide }) {
  const { colors } = pen;
  const x = isWide ? stage.x + 12 : 25;
  const y = isWide ? stage.y + 20 : 84;
  pen.ways(
    [
      [
        [x + 7.5, y - 7.5],
        [x, y],
        [x + 7.5, y + 7.5],
      ],
    ],
    { color: colors.ink, width: 1.7 },
  );
  if (!isWide) {
    pen.write(TITLE, { x: 54, y: y + 5.5 }, { color: colors.ink, size: 15, weight: 600 });
  }
}

/**
 * Draws what iOS shows on an upright iPhone: the camera, the time, the battery and the edge below.
 *
 * @param {Pen} pen draws
 */
function drawStatus(pen) {
  const { ink } = pen.colors;
  pen.pill({ x: 159, y: 14, width: 122, height: 35, radius: 17.5 }, '#000000');
  pen.write('9:41', { x: 82, y: 38 }, { color: ink, size: 17, weight: 600, align: 'center' });
  const battery = { x: 346, y: 25.5, width: 24, height: 12, radius: 3.8 };
  pen.rim(battery, { color: ink, width: 1, opacity: 0.4 });
  pen.pill({ x: 348, y: 27.5, width: 20, height: 8, radius: 2.2 }, ink);
  pen.pill({ x: 150, y: 848, width: 140, height: 5, radius: 2.5 }, ink);
}

/**
 * Draws how many bars a finger marks.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawBubble(pen, { marking, practice, finger, isWide }) {
  if (marking === null) {
    return;
  }
  const { colors } = pen;
  const { from, to } = marking;
  const count = practice.song.bars.filter(([bar]) => bar >= from && bar < to).length;
  const radius = 58;
  const x = isWide ? Math.max(8, finger.point.x - 146) + radius : finger.point.x;
  const y = finger.point.y + 26 + radius;
  pen.pill(
    { x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius, radius },
    colors.ink,
  );
  const words = { color: colors.ground, align: /** @type {const} */ ('center') };
  pen.write(String(count), { x, y: y + 9 }, { ...words, size: 40, weight: 600 });
  pen.write(count === 1 ? 'bar' : 'bars', { x, y: y + 29 }, { ...words, size: 13, opacity: 0.75 });
}

/**
 * Draws the finger that shows how the app is used.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawFinger({ context, colors }, { finger, isWide, open }) {
  const { point, presence, press } = finger;
  if (presence <= 0) {
    return;
  }
  const isOnPanel = isWide && open > 0.6 && point.x < 234;
  const color = isOnPanel ? COLORS.dark.touch : colors.touch;
  context.globalAlpha = presence;
  context.beginPath();
  context.arc(point.x, point.y, mix(24, 19, press), 0, 2 * Math.PI);
  context.fillStyle = `rgba(${color},${mix(0.1, 0.26, press)})`;
  context.fill();
  context.strokeStyle = `rgba(${color},${mix(0.35, 0.6, press)})`;
  context.lineWidth = 1.5;
  context.stroke();
}

/** The app on a canvas. */
export class App {
  /** @type {CanvasRenderingContext2D} */
  #context;

  /** @type {Notes} */
  #notes;

  /** @type {Record<Look, string[]>} */
  #tints;

  /**
   * Takes a canvas and a song.
   *
   * @param {CanvasRenderingContext2D} context the canvas
   * @param {Score} score the song as the app drew it
   * @param {{ isWide: boolean }} shape whether the iPhone lies on its side
   */
  constructor(context, score, shape) {
    this.#context = context;
    this.#notes = new Notes(score, shape);
    this.#tints = {
      light: score.tints.map(([light]) => light),
      dark: score.tints.map(([, dark]) => dark),
    };
  }

  /**
   * Draws the screen as it is now.
   *
   * @param {Screen} screen what is on the screen
   * @param {Look} look light or dark
   */
  draw(screen, look) {
    const pen = new Pen(this.#context, COLORS[look]);
    const tints = this.#tints[look];
    pen.box({ x: 0, y: 0, ...screen.size }, pen.colors.ground);
    drawSongGround(pen, screen);
    this.#notes.draw(pen, screen, tints);
    this.#notes.drawSong(pen, screen, tints);
    if (screen.isWide) {
      drawIsland(pen, screen, look);
    } else {
      drawBelow(pen, screen);
      drawStatus(pen);
    }
    drawBack(pen, screen);
    drawBubble(pen, screen);
    drawFinger(pen, screen);
  }
}
