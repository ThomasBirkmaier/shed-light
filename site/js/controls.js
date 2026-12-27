/**
 * Draws the tempo and the levels: on its side, they are small beside the camera and grow out of it;
 * upright, they stand below the notes.
 */

import { clamp, mix } from './numbers.js';
import { COLORS, Pen } from './pen.js';
import { PARTS, originalTempo, shareOfTempo } from './practice.js';
import { LEVEL_NAME } from './screen.js';

/** @typedef {import('./pen.js').Look} Look */
/** @typedef {import('./practice.js').Part} Part */
/** @typedef {import('./screen.js').Point} Point */
/** @typedef {import('./screen.js').Screen} Screen */

/** The large number in the panel, and how small it is beside the camera. */
const NUMBER = { size: 50, weight: 500, spacing: -2.3, small: 0.44 };

/** The large number of an upright iPhone. */
const UPRIGHT_NUMBER = { size: 68, weight: 500, spacing: -3.2 };

/** The middle of the camera from the left, while the iPhone lies on its side. */
const CAMERA = 30.5;

/** The left edge of what stands in the panel. */
const PANEL = 56;

/** How pale the controls are of which none is held. */
const PALE = 0.4;

/**
 * What the large number says: the tempo, or the level that a finger holds.
 *
 * @param {Screen} screen what is on the screen
 * @returns {{ number: string, unit: string, opacity: number }} the number, and how much of it shows
 */
function reading({ hold, practice }) {
  const { part, share } = hold;
  if (part === null || part === 'tempo') {
    return { number: String(practice.tempo), unit: 'BPM', opacity: 1 };
  }
  // The number rolls away, and the other one takes its place.
  const opacity = Math.abs(share * 2 - 1);
  return share > 0.5
    ? { number: String(Math.round(practice.levels[part] * 100)), unit: '%', opacity }
    : { number: String(practice.tempo), unit: 'BPM', opacity };
}

/**
 * The color of a level: red while its part is silent.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {Part} part the part of the sound
 * @returns {string} the color
 */
function levelColor({ colors }, { practice }, part) {
  return practice.isMuted[part] ? colors.red : colors.ink;
}

/**
 * Draws one level that stands upright.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {Part} part the part of the sound
 */
function drawUprightLevel(pen, screen, part) {
  const box = screen.level(part);
  const x = box.x + box.width / 2;
  const length = box.height - LEVEL_NAME;
  const strength = screen.strength(part);
  const width = screen.thickness(part);
  const height = Math.max(width, length * screen.practice.levels[part]);
  const y = box.y + length - height;
  const opacity = strength * (screen.practice.isMuted[part] ? 0.5 : 1);
  pen.box({ x: x - 0.5, y: box.y, width: 1, height: length }, pen.colors.faint, strength);
  pen.pill(
    { x: x - width / 2, y, width, height, radius: width / 2 },
    levelColor(pen, screen, part),
    opacity,
  );
}

/**
 * Draws one level that lies below its name.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {Part} part the part of the sound
 */
function drawFlatLevel(pen, screen, part) {
  const { x, y, width: length } = screen.level(part);
  const strength = screen.strength(part);
  const height = screen.thickness(part);
  const width = Math.max(height, length * screen.practice.levels[part]);
  const opacity = strength * (screen.practice.isMuted[part] ? 0.5 : 1);
  drawLevelName(pen, screen, part, { x, y: y + 17, size: 14 });
  pen.box({ x, y: y + 32.5, width: length, height: 1 }, pen.colors.faint, strength);
  pen.pill(
    { x, y: y + 33 - height / 2, width, height, radius: height / 2 },
    levelColor(pen, screen, part),
    opacity,
  );
}

/**
 * Writes the name of a level.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {Part} part the part of the sound
 * @param {Point & { size: number, opacity?: number, align?: CanvasTextAlign }} place where the name
 *   stands, and how large
 */
function drawLevelName(pen, screen, part, { x, y, size, opacity = 1, align = 'left' }) {
  const isMuted = screen.practice.isMuted[part];
  const name = `${part.charAt(0).toUpperCase()}${part.slice(1)}`;
  pen.write(
    name,
    { x, y },
    {
      color: levelColor(pen, screen, part),
      size,
      weight: isMuted ? 400 : 600,
      opacity: opacity * screen.strength(part) * (isMuted ? 0.6 : 1),
      align,
    },
  );
}

/**
 * Draws the bar of the tempo. A short line marks the original once the drummer has left it.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {number} opacity how much of it shows, from 0 to 1
 */
function drawTempoBar(pen, screen, opacity) {
  const { x, y, width: length, height: space } = screen.tempoBar;
  const { speed } = screen.practice;
  const { colors } = pen;
  const middle = y + (screen.isWide ? space / 2 : 18);
  const height = screen.thickness('tempo');
  const width = Math.max(height, length * shareOfTempo(speed));
  const strength = opacity * screen.strength('tempo');
  pen.box({ x, y: middle - 0.5, width: length, height: 1 }, colors.faint, strength);
  pen.pill({ x, y: middle - height / 2, width, height, radius: height / 2 }, colors.ink, strength);
  if (speed !== 1) {
    const original = { x: x + length * shareOfTempo(1), y: middle - 7, width: 1, height: 14 };
    pen.box(original, colors.muted, strength);
  }
}

/**
 * Draws what brings the original tempo back: a button, or a word while the tempo is the original.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {Point & { size: number, opacity: number, side: 'left' | 'right' }} place where it stands,
 *   and with which side
 */
function drawOriginal(pen, { practice, hold }, { x, y, size, opacity, side }) {
  const { colors } = pen;
  const isOriginal = practice.speed === 1;
  const text = isOriginal ? 'Original' : `Original ${originalTempo(practice.place)}`;
  const padding = isOriginal ? 1 : 13;
  const words = { size, weight: isOriginal ? 400 : 500 };
  const width = pen.measure(text, words) + 2 * padding;
  const left = side === 'left' ? x : x - width;
  const strength = opacity * (hold.part === null ? 1 : mix(1, PALE, hold.share));
  const color = isOriginal ? colors.muted : colors.ink;
  pen.write(
    text,
    { x: left + padding, y: y + size * 0.36 },
    { ...words, color, opacity: strength },
  );
  if (!isOriginal) {
    pen.rim(
      { x: left + 0.5, y: y - 14.5, width: width - 1, height: 29, radius: 14.5 },
      { color: colors.rim, width: 1, opacity: strength },
    );
  }
}

/**
 * Draws the metronome that opens the settings of the click.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {Point & { opacity: number }} place its middle, and how much of it shows
 */
function drawMetronome(pen, { hold }, { x, y, opacity }) {
  pen.ways(
    [
      [
        [x - 3.2, y - 9],
        [x + 3.2, y - 9],
        [x + 8, y + 9],
        [x - 8, y + 9],
        [x - 3.2, y - 9],
      ],
      [
        [x - 6.4, y + 4],
        [x + 6.4, y + 4],
      ],
      [
        [x, y + 4],
        [x + 8.5, y - 7],
      ],
    ],
    { color: pen.colors.muted, width: 1.3, opacity: opacity * mix(1, PALE, hold.share) },
  );
}

/**
 * Draws the tempo and the levels, small beside the camera or large in the panel.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawPanelValues(pen, screen) {
  const { open } = screen;
  const { context, colors } = pen;
  const { number, opacity } = reading(screen);
  const { small, ...words } = NUMBER;
  const width = pen.measure(number, words) + NUMBER.spacing;
  const scale = mix(small, 1, open);
  context.save();
  context.translate(mix(CAMERA - (width * small) / 2, PANEL, open), mix(88, 53, open));
  context.scale(scale, scale);
  pen.write(number, { x: 0, y: 18 }, { ...words, color: colors.ink, opacity });
  context.restore();
  for (const part of PARTS) {
    drawUprightLevel(pen, screen, part);
  }
}

/**
 * Draws the panel without its numbers and bars.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {number} opacity how much of it shows, from 0 to 1
 */
function drawPanel(pen, screen, opacity) {
  const text = reading(screen);
  const width = pen.measure(text.number, NUMBER);
  pen.write(
    text.unit,
    { x: PANEL + width + 3, y: 71 },
    {
      color: pen.colors.muted,
      size: 19,
      opacity: opacity * text.opacity,
    },
  );
  drawOriginal(pen, screen, { x: PANEL, y: 103, size: 14, opacity, side: 'left' });
  drawTempoBar(pen, screen, opacity);
  for (const part of PARTS) {
    const { x: left, y: top, width: space, height } = screen.level(part);
    const x = left + space / 2;
    drawLevelName(pen, screen, part, {
      x,
      y: top + height - 7,
      size: 12.5,
      opacity,
      align: 'center',
    });
  }
  const click = screen.level('click');
  drawMetronome(pen, screen, { x: click.x + click.width / 2, y: 402, opacity });
  // The handle at the edge.
  pen.pill({ x: 222, y: 198, width: 4, height: 44, radius: 2 }, '#FFFFFF', 0.4 * opacity);
}

/**
 * Draws the tempo and the levels of an iPhone on its side, with the black ground that grows out of
 * the camera.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {Look} look light or dark
 */
export function drawIsland(pen, screen, look) {
  const { open } = screen;
  const { context, colors } = pen;
  const box = {
    x: mix(13, 8, open),
    y: mix(159, 8, open),
    width: mix(35, 226, open),
    height: mix(122, 424, open),
    radius: mix(17.5, 47, open),
  };
  // Outside of the panel the small values are dark on the ground; inside they are light on black.
  drawPanelValues(pen, screen);
  pen.write(
    'BPM',
    { x: CAMERA, y: 110 },
    {
      color: colors.ink,
      size: 10,
      weight: 600,
      opacity: 0.6 * clamp(1 - open / 0.2, 0, 1),
      align: 'center',
    },
  );
  context.save();
  pen.pill(box, '#000000');
  if (look === 'dark') {
    pen.rim(box, { color: 'rgba(255,255,255,0.17)', width: 1 });
  }
  context.clip();
  const inside = new Pen(context, COLORS.dark);
  const content = clamp((open - 0.5) / 0.42, 0, 1);
  if (content > 0) {
    drawPanel(inside, screen, content);
  }
  if (open > 0.02) {
    drawPanelValues(inside, screen);
  }
  context.restore();
}

/**
 * Draws the tempo and the levels of an upright iPhone.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
export function drawBelow(pen, screen) {
  const { below } = screen;
  const { colors } = pen;
  const { number, unit, opacity } = reading(screen);
  const y = below + 60;
  const width = pen.write(number, { x: 18, y }, { ...UPRIGHT_NUMBER, color: colors.ink, opacity });
  pen.write(unit, { x: 18 + width + 5, y }, { color: colors.muted, size: 30, opacity });
  drawOriginal(pen, screen, { x: 420, y: below + 36, size: 15, opacity: 1, side: 'right' });
  drawTempoBar(pen, screen, 1);
  for (const part of PARTS) {
    drawFlatLevel(pen, screen, part);
  }
  drawMetronome(pen, screen, { x: 409, y: screen.level('click').y + 22, opacity: 1 });
}
