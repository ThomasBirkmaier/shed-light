/**
 * Draws notes. The app itself drew them into `data/song.json`, once at each end of the zoom, as simple
 * marks such as a box or a line. In between, every number lies in between as well.
 */

/** The kinds of marks, by their number in the file. */
const BOX = 0;
const ELLIPSE = 1;
const RING = 2;
const FRAME = 3;
const SHAPE = 4;
const OUTLINE = 6;
const WAVE = 7;
const LABEL = 8;

/** The letters of the system, as in the app. */
export const FONT = '-apple-system, BlinkMacSystemFont, "SF Pro Text", Inter, system-ui, sans-serif';

/**
 * One mark: its kind, its tint, its opacity, then its numbers. A label ends with its text.
 * @typedef {[number, number, number, ...number[]] | [8, number, number, number, number, number, number, string]} Mark
 */

/** @typedef {{ scale: number, marks: Mark[] }} Drawing The marks at one end of the zoom. */

/**
 * @param {Mark} mark
 * @param {number} index
 */
const number = (mark, index) => /** @type {number} */ (mark[index]);

/** @param {Mark} mark @returns {[number, number]} where it begins and ends */
const reach = (mark) => {
  const [kind] = mark;
  if (kind === LABEL) return [number(mark, 3), number(mark, 3) + 120];
  if (kind <= FRAME) {
    const more = kind === ELLIPSE || kind === RING ? number(mark, 6) : 0;
    return [number(mark, 3) - more, number(mark, 3) + number(mark, 5) + more];
  }
  const last = kind === SHAPE ? mark.length : mark.length - 1;
  let from = Infinity;
  let to = -Infinity;
  for (let index = 3; index < last; index += 2) {
    from = Math.min(from, number(mark, index));
    to = Math.max(to, number(mark, index));
  }
  return [from, to];
};

/** Marks that can be drawn at every zoom between two. */
export class Sheet {
  /** @type {Drawing} */ #near;
  /** @type {Drawing} */ #far;
  /** @type {{ from: Float64Array, to: Float64Array }[]} */ #reaches;

  /** @param {Drawing} far @param {Drawing} [near] */
  constructor(far, near = far) {
    this.#far = far;
    this.#near = near;
    this.#reaches = [far, near].map(({ marks }) => {
      const all = marks.map(reach);
      return { from: Float64Array.from(all, ([from]) => from), to: Float64Array.from(all, ([, to]) => to) };
    });
  }

  /**
   * @param {CanvasRenderingContext2D} context
   * @param {{ scale: number, left?: number, right?: number, tints: string[], opacity?: number }} view
   *   `left` and `right` are the part to draw, in points from the start of the song.
   */
  draw(context, { scale, left = -Infinity, right = Infinity, tints, opacity = 1 }) {
    const width = this.#near.scale - this.#far.scale;
    const share = width === 0 ? 0 : (scale - this.#far.scale) / width;
    const [far, near] = this.#reaches;
    if (!far || !near) return;
    for (let index = 0; index < this.#far.marks.length; index += 1) {
      const first = this.#far.marks[index];
      const second = this.#near.marks[index];
      if (!first || !second) continue;
      const from = mix(far.from[index] ?? 0, near.from[index] ?? 0, share);
      const to = mix(far.to[index] ?? 0, near.to[index] ?? 0, share);
      if (to < left || from > right) continue;
      drawMark(context, first, second, share, tints, opacity);
    }
  }
}

/** @param {number} first @param {number} second @param {number} share */
export const mix = (first, second, share) => first + (second - first) * share;

/**
 * @param {CanvasRenderingContext2D} context
 * @param {Mark} first
 * @param {Mark} second
 * @param {number} share
 * @param {string[]} tints
 * @param {number} opacity
 */
const drawMark = (context, first, second, share, tints, opacity) => {
  /** @param {number} index */
  const at = (index) => mix(number(first, index), number(second, index), share);
  const [kind, tint] = first;
  const color = tints[tint] ?? '#808080';
  context.globalAlpha = at(2) * opacity;
  context.fillStyle = color;
  context.strokeStyle = color;
  if (kind === LABEL) {
    context.font = `${at(6)} ${at(5)}px ${FONT}`;
    context.textBaseline = 'alphabetic';
    context.textAlign = 'left';
    context.fillText(String(first[7]), at(3), at(4));
    return;
  }
  context.beginPath();
  if (kind === BOX || kind === FRAME) {
    const lead = Math.max(0, at(7));
    const end = Math.max(0, at(8));
    if (lead === 0 && end === 0) context.rect(at(3), at(4), at(5), at(6));
    else context.roundRect(at(3), at(4), at(5), at(6), [lead, end, end, lead]);
  } else if (kind === ELLIPSE || kind === RING) {
    const width = at(5) / 2;
    const height = at(6) / 2;
    context.ellipse(at(3) + width, at(4) + height, width, height, at(7), 0, 2 * Math.PI);
  } else {
    const last = kind === SHAPE ? first.length : first.length - 1;
    context.moveTo(at(3), at(4));
    for (let index = 5; index < last; index += 2) {
      if (kind === WAVE) {
        const middle = (at(index - 2) + at(index)) / 2;
        context.bezierCurveTo(middle, at(index - 1), middle, at(index + 1), at(index), at(index + 1));
      } else {
        context.lineTo(at(index), at(index + 1));
      }
    }
    if (kind === SHAPE || kind === OUTLINE) context.closePath();
  }
  if (kind === BOX || kind === ELLIPSE || kind === SHAPE) {
    context.fill();
  } else {
    context.lineWidth = at(first.length - 1);
    context.lineCap = 'round';
    context.lineJoin = 'round';
    context.stroke();
  }
};
