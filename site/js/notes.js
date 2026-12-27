/** Draws the upper part of the screen: the notes, and the whole song below them. */

import { clamp } from './numbers.js';
import { HEAD, NAMES, SONG } from './screen.js';
import { Sheet } from './sheet.js';

/** @typedef {import('./pen.js').Pen} Pen */
/** @typedef {import('./practice.js').Range} Range */
/** @typedef {import('./practice.js').Song} Song */
/** @typedef {import('./screen.js').Box} Box */
/** @typedef {import('./screen.js').Screen} Screen */
/** @typedef {import('./sheet.js').Mark} Mark */

/**
 * The notes at one end of the zoom.
 *
 * @typedef {object} Stage
 * @property {number} scale points for a sixteenth
 * @property {Mark[]} ground the bars and the fills behind the hits
 * @property {Mark[]} hits what the drummer plays
 * @property {Mark[]} names the names of the lines
 * @property {[from: number, to: number, marks: Mark[]][]} sounds the hits while they sound
 */

/**
 * The song below the notes.
 *
 * @typedef {object} Line
 * @property {number} scale points for a sixteenth
 * @property {Mark[]} ground the bars and the fills behind the hits
 * @property {Mark[]} loopGround the same in what repeats
 * @property {Mark[]} hits what the drummer plays
 */

/**
 * What the app drew: each picture at the smallest and at the largest size.
 *
 * @typedef {object} Pictures
 * @property {[light: string, dark: string][]} tints the colors, by their number in the marks
 * @property {Stage[]} wide the notes on an iPhone on its side
 * @property {Stage[]} tall the notes on an upright iPhone
 * @property {Line[]} miniWide the whole song on an iPhone on its side
 * @property {Line[]} miniTall the whole song on an upright iPhone
 */

/** @typedef {Song & Pictures} Score The song as the app drew it. */

/** The strong line of what repeats stands this far below the edge of the notes. */
const LINE = 9;

/** The same in the song below them. */
const SONG_LINE = 8;

/** How much higher the line lies there for marked bars that are a part of the section. */
const LIFT = 5.5;

/** How much of the line shows for bars that wait until a section no longer repeats. */
const WAITING = 0.6;

/** How much of the line shows for bars that only a touch brings back. */
const RESTING = 0.3;

/** How much of that line stays at the edge while its bars are out of view, in points. */
const STUB = 12;

/** How much of the hits shows once they are played. */
const PLAYED = 0.38;

/**
 * Whether a file holds a song as the app drew it. The page brings the file itself, so this only finds
 * out whether it is that file at all.
 *
 * @param {unknown} value what the file holds
 * @returns {value is Score} true if it does
 */
export function isScore(value) {
  const parts = ['end', 'sections', 'bars', 'tints', 'wide', 'tall', 'miniWide', 'miniTall'];
  return typeof value === 'object' && value !== null && parts.every((part) => part in value);
}

/**
 * Joins the marks at both ends of the zoom.
 *
 * @template {{ scale: number }} T a drawing with its size
 * @param {readonly T[]} ends the smallest drawing, then the largest
 * @param {(end: T) => Mark[]} marks takes the marks from a drawing
 * @returns {Sheet} what can be drawn between both
 * @throws {Error} if there is no drawing
 */
function join(ends, marks) {
  const [far, near] = ends.map((end) => ({ scale: end.scale, marks: marks(end) }));
  if (far === undefined) {
    throw new Error('The song has no notes');
  }
  return new Sheet(far, near);
}

/**
 * Draws the lines over the song: a strong one over what repeats, pale ones over what rests.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawLoops(pen, { song, songScale: scale, practice }) {
  const { loop, resting } = practice;
  const left = song.x + SONG.edge;
  const y = song.y + SONG_LINE;
  for (const { from, to, isLifted, isWaiting } of resting) {
    const line = { from: left + from * scale, to: left + to * scale, y: isLifted ? y - LIFT : y };
    pen.mark(line, isWaiting ? WAITING : RESTING);
  }
  if (loop) {
    pen.mark({ from: left + loop.from * scale, to: left + loop.to * scale, y }, 1);
  }
}

/** The notes of a song, ready to be drawn on a screen. */
export class Notes {
  /** @type {Sheet} */
  #ground;

  /** @type {Sheet} */
  #hits;

  /** @type {Sheet} */
  #names;

  /** @type {{ from: number, to: number, sheet: Sheet }[]} */
  #sounds;

  /** @type {Sheet} */
  #songGround;

  /** @type {Sheet} */
  #loopGround;

  /** @type {Sheet} */
  #songHits;

  /**
   * Takes the drawings for one shape of the screen.
   *
   * @param {Score} score the song as the app drew it
   * @param {{ isWide: boolean }} shape whether the iPhone lies on its side
   */
  constructor(score, { isWide }) {
    const stages = isWide ? score.wide : score.tall;
    const lines = isWide ? score.miniWide.toReversed() : score.miniTall;
    this.#ground = join(stages, ({ ground }) => ground);
    this.#hits = join(stages, ({ hits }) => hits);
    this.#names = join(stages, ({ names }) => names);
    this.#sounds = (stages[0]?.sounds ?? []).map(([from, to], index) => ({
      from,
      to,
      sheet: join(stages, ({ sounds }) => sounds[index]?.[2] ?? []),
    }));
    this.#songGround = join(lines, ({ ground }) => ground);
    this.#loopGround = join(lines, ({ loopGround }) => loopGround);
    this.#songHits = join(lines, ({ hits }) => hits);
  }

  /**
   * Draws the notes.
   *
   * @param {Pen} pen draws
   * @param {Screen} screen what is on the screen
   * @param {readonly string[]} tints the colors of the notes
   */
  draw(pen, screen, tints) {
    const { x, y, width, height } = screen.stage;
    const area = { x: x + 48, y, width: width - 48 + (screen.isWide ? 4 : 0), height };
    pen.within(area, { x: 0, y: 0 }, () => {
      this.#drawHits(pen, screen, tints);
      drawLoop(pen, screen);
      const stick = screen.x(screen.practice.place);
      pen.stick({ x: stick, top: y + 32, bottom: y + height });
    });
    pen.context.save();
    pen.context.translate(x, y);
    this.#names.draw(pen.context, { scale: screen.view.scale, tints });
    pen.context.restore();
  }

  /**
   * Draws the song below the notes.
   *
   * @param {Pen} pen draws
   * @param {Screen} screen what is on the screen
   * @param {readonly string[]} tints the colors of the notes
   */
  drawSong(pen, screen, tints) {
    const { context, colors } = pen;
    const { song, songScale: scale, practice } = screen;
    const { loop } = practice;
    const height = screen.isWide ? 85 : 99;
    const start = { x: song.x + SONG.edge, y: song.y + SONG.top };

    /**
     * The picture of a part of the song.
     *
     * @param {Range} part where it begins and ends in the song
     * @returns {Box} where it is
     */
    function place({ from, to }) {
      return { x: start.x + from * scale, y: start.y, width: (to - from) * scale, height };
    }
    pen.within(place({ from: 0, to: practice.song.end }), start, () => {
      this.#songGround.draw(context, { scale, tints });
      this.#songHits.draw(context, { scale, tints, opacity: loop ? 0.42 : 0.6 });
    });
    if (loop) {
      pen.box(place(loop), colors.loop);
    }
    pen.within(place(loop ?? barsInView(screen)), start, () => {
      if (loop) {
        this.#loopGround.draw(context, { scale, tints });
      }
      this.#songHits.draw(context, { scale, tints });
    });
    for (const [from] of practice.song.sections.slice(1)) {
      pen.box({ x: start.x + from * scale - 1, y: start.y, width: 2, height }, colors.ground);
    }
    drawLoops(pen, screen);
    const bottom = start.y + height;
    pen.stick({ x: start.x + practice.place * scale, top: song.y, bottom: bottom + 4 });
    drawSectionNames(pen, screen, bottom + 17);
  }

  /**
   * Draws the hits: pale once they are played, and bright while they sound.
   *
   * @param {Pen} pen draws
   * @param {Screen} screen what is on the screen
   * @param {readonly string[]} tints the colors of the notes
   */
  #drawHits(pen, screen, tints) {
    const { context } = pen;
    const { stage, view, practice } = screen;
    const { x, y, height } = stage;
    const { place } = practice;
    const left = view.left * view.scale;
    const all = {
      scale: view.scale,
      tints,
      left: left - 4,
      right: left + stage.width - NAMES,
    };
    const start = { x: screen.x(0), y };
    const stick = screen.x(place);
    const end = x + stage.width + 4;
    const whole = { x, y, width: end - x, height };
    pen.within(whole, start, () => {
      this.#ground.draw(context, all);
    });
    drawSign(pen, screen);
    pen.within({ ...whole, width: stick - x }, start, () => {
      this.#hits.draw(context, { ...all, opacity: PLAYED });
    });
    pen.within({ ...whole, x: stick, width: end - stick }, start, () => {
      this.#hits.draw(context, all);
    });
    pen.within(whole, start, () => {
      for (const { from, to, sheet } of this.#sounds) {
        if (place >= from && place < to) {
          sheet.draw(context, { scale: view.scale, tints });
        }
      }
    });
  }
}

/**
 * Draws what repeats: a strong line above it, and everything else pale.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawLoop(pen, screen) {
  const { stage, practice, marking } = screen;
  const { x, y, width, height } = stage;
  const { colors } = pen;
  const line = y + LINE;
  const loop = marking ?? practice.loop;
  if (practice.loop && !marking) {
    const from = screen.x(practice.loop.from);
    const to = screen.x(practice.loop.to);
    const pale = 0.74;
    pen.box({ x, y: line, width: from - 1 - x, height }, colors.ground, pale);
    pen.box({ x: to + 1, y: line, width: x + width + 4 - to, height }, colors.ground, pale);
  }
  pen.box({ x: x + 48, y: line - 0.5, width, height: 1 }, colors.hairline);
  if (!marking) {
    const start = x + 48;
    const end = x + width + (screen.isWide ? 4 : 0);
    for (const { from, to, isWaiting, isLifted } of practice.resting) {
      // A short piece stays at the edge if the bars are out of view.
      pen.mark(
        {
          from: Math.max(start, Math.min(screen.x(from), end - STUB)),
          to: Math.min(end, Math.max(screen.x(to), start + STUB)),
          y: line - (isLifted ? 7 : 0),
        },
        isWaiting ? WAITING : RESTING,
      );
    }
  }
  if (loop) {
    pen.mark({ from: screen.x(loop.from), to: screen.x(loop.to), y: line });
  }
}

/**
 * The bars that the notes show.
 *
 * @param {Screen} screen what is on the screen
 * @returns {Range} from the first bar to the end of the last one
 */
function barsInView({ practice, stage, view }) {
  const { end } = practice.song;
  const first = clamp(view.left, 0, end);
  const last = clamp(view.left + (stage.width - NAMES) / view.scale, 0, end);
  return { from: practice.bar(first)[0], to: last >= end ? end : practice.bar(last)[1] };
}

/**
 * Draws the play sign behind the notes while nothing plays.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 */
function drawSign({ context, colors }, { sign, middle, stage, isWide }) {
  if (sign === 0) {
    return;
  }
  const { x, y } = middle;
  const least = Math.min(stage.width - NAMES, stage.height - HEAD);
  const size = least * (isWide ? 0.3 : 0.22) * (1 + 0.12 * (1 - sign));
  const left = x - 0.6 * size;
  const right = x + 0.9 * size;
  const half = 0.86 * size;
  const radius = 0.1 * size;
  context.globalAlpha = 0.075 * sign;
  context.fillStyle = colors.ink;
  context.beginPath();
  context.moveTo(left, y);
  context.arcTo(left, y - half, right, y, radius);
  context.arcTo(right, y, left, y + half, radius);
  context.arcTo(left, y + half, left, y, radius);
  context.closePath();
  context.fill();
}

/**
 * Writes the names of the sections below the song. The one that plays also shows its bar.
 *
 * @param {Pen} pen draws
 * @param {Screen} screen what is on the screen
 * @param {number} y the base line of the names
 */
function drawSectionNames(pen, { practice, song, songScale, isWide }, y) {
  const { colors } = pen;
  const { place } = practice;
  const start = song.x + SONG.edge;
  const size = isWide ? 13 : 11.5;
  for (const [from, to, name] of practice.song.sections) {
    const isCurrent = place >= from && place < to;
    const x = start + from * songScale + 5;
    const width = pen.write(
      name,
      { x, y },
      {
        size,
        weight: isCurrent ? 600 : 400,
        color: isCurrent ? colors.ink : colors.muted,
      },
    );
    if (isCurrent) {
      const count = practice.song.bars.filter(([bar]) => bar >= from && bar < to).length;
      const bar = `${practice.bar(place)[2]} / ${count}`;
      const after = x + width + 7;
      if (after + pen.measure(bar, { size: 12 }) < start + to * songScale - 2) {
        pen.write(bar, { x: after, y }, { size: 12, color: colors.muted });
      }
    }
  }
}
