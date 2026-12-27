/**
 * The practice screen of the app, drawn on a canvas in the points of an iPhone: on its side with the
 * tempo and the levels behind the camera, or upright with both below the notes. All places and sizes
 * are those of the app.
 */

import { Camera, PARTS, Practice } from './practice.js';
import { FONT, Sheet, mix } from './sheet.js';

/** @typedef {import('./practice.js').Part} Part */
/** @typedef {import('./practice.js').Range} Range */
/** @typedef {import('./sheet.js').Mark} Mark */
/** @typedef {{ x: number, y: number }} Point */
/** @typedef {{ x: number, y: number, width: number, height: number }} Box */
/**
 * @typedef {object} Stage
 * @property {number} scale
 * @property {number} height
 * @property {Mark[]} ground
 * @property {Mark[]} hits
 * @property {Mark[]} names
 * @property {[number, number, Mark[]][]} sounds
 */
/** @typedef {{ scale: number, height: number, ground: Mark[], loopGround: Mark[], hits: Mark[] }} Line */
/**
 * @typedef {import('./practice.js').Song & {
 *   tints: [string, string][], wide: Stage[], tall: Stage[], miniWide: Line[], miniTall: Line[]
 * }} Score
 */

const COLORS = {
  light: {
    ground: '#F8F8F8', ink: '#111111', muted: '#6D6D6D', faint: '#A9A9A9', rim: '#9B9B9B', red: '#D6322C',
    hairline: '#DADADA', song: '238,238,238', loop: '#FFFFFF', touch: '17,17,17',
  },
  dark: {
    ground: '#060606', ink: '#F3F3F3', muted: '#939393', faint: '#5E5E5E', rim: '#6A6A6A', red: '#FF5A52',
    hairline: '#2C2C2C', song: '20,20,20', loop: '#1D1D1D', touch: '243,243,243',
  },
};

/** The names stand here, before the notes. */
const NAMES = 52;
/** The part above the notes that belongs to the bars that repeat. */
const HEAD = 54;
const LINE = 9;
/** The song below the notes. */
const SONG = { height: 138, top: 14, names: 25, loop: 8 };

/** @param {number} value @param {number} least @param {number} most */
const clamp = (value, least, most) => Math.min(Math.max(value, least), most);

/** @param {Stage[] | Line[]} stages @param {'ground' | 'hits' | 'names'} part */
const sheet = (stages, part) => {
  const [far, near] = stages.map((stage) => ({
    scale: stage.scale,
    marks: part in stage ? /** @type {Record<string, Mark[]>} */ (/** @type {unknown} */ (stage))[part] ?? [] : [],
  }));
  if (!far) throw new Error('The song has no notes');
  return new Sheet(far, near);
};

/** A finger on the screen, as the page shows it. */
export class Finger {
  /** @type {Point} */ point = { x: 0, y: 0 };
  /** How much of it is there, and how hard it presses, from 0 to 1. */
  presence = 0;
  press = 0;
}

/** The practice screen. */
export class Screen {
  /** @type {Sheet} */ #ground;
  /** @type {Sheet} */ #hits;
  /** @type {Sheet} */ #names;
  /** @type {{ from: number, to: number, sheet: Sheet }[]} */ #sounds;
  /** @type {Sheet} */ #songGround;
  /** @type {Sheet} */ #loopGround;
  /** @type {Sheet} */ #songHits;
  /** @type {Camera} */ #camera;
  /** @type {{ left: number, scale: number }} */ #view = { left: 0, scale: 1 };
  /** @type {CanvasRenderingContext2D} */ #context;
  #sign = 1;
  #speed = 0;
  /** @type {{ part: Part | 'tempo' | null, share: number }} */ #held = { part: null, share: 0 };

  /** The bars that a finger marks right now. @type {Range | null} */
  marking = null;
  /** Whether the tempo and the levels are out, and how far. */
  isOpen = false;
  open = 0;
  /** What a finger holds. @type {Part | 'tempo' | null} */
  held = null;

  /**
   * @param {CanvasRenderingContext2D} context
   * @param {Score} score
   * @param {{ isWide: boolean }} shape
   */
  constructor(context, score, { isWide }) {
    const stages = isWide ? score.wide : score.tall;
    const lines = isWide ? [...score.miniWide].reverse() : score.miniTall;
    this.#context = context;
    this.score = score;
    this.isWide = isWide;
    this.size = isWide ? { width: 956, height: 440 } : { width: 440, height: 860 };
    this.practice = new Practice(score);
    this.finger = new Finger();
    this.#ground = sheet(stages, 'ground');
    this.#hits = sheet(stages, 'hits');
    this.#names = sheet(stages, 'names');
    const [far, near] = stages;
    if (!far || !near) throw new Error('The song has no notes');
    this.#sounds = far.sounds.map(([from, to, marks], index) => ({
      from,
      to,
      sheet: new Sheet({ scale: far.scale, marks }, { scale: near.scale, marks: near.sounds[index]?.[2] ?? marks }),
    }));
    this.#songGround = sheet(lines, 'ground');
    this.#loopGround = sheet(lines.map((line) => ({ ...line, ground: line.loopGround })), 'ground');
    this.#songHits = sheet(lines, 'hits');
    this.#camera = new Camera(
      isWide ? { scale: 10.5, least: 7, widest: 17, beat: 0.3 } : { scale: 7, least: 5, widest: 12, beat: 0.3 },
    );
  }

  /** The notes, from their names to their end. @returns {Box} */
  get stage() {
    if (!this.isWide) return { x: 20, y: 104, width: 420, height: 380 };
    const left = Math.round(mix(62, 242, this.open) * 2) / 2;
    return { x: left, y: 14, width: 926 - left, height: 288 };
  }

  /** The song below the notes. @returns {Box} */
  get song() {
    const { stage } = this;
    return {
      x: this.isWide ? stage.x : 0,
      y: stage.y + stage.height,
      width: this.isWide ? stage.width : 440,
      height: SONG.height,
    };
  }

  /** Points for a sixteenth in the song below the notes. */
  get #songScale() {
    return (this.song.width - 40) / this.score.end;
  }

  /** Where a place of the song is in the notes. @param {number} place @returns {number} */
  x(place) {
    return this.stage.x + NAMES + (place - this.#view.left) * this.#view.scale;
  }

  /** The place of the song at a point of the notes. @param {number} x @returns {number} */
  place(x) {
    return this.#view.left + (x - this.stage.x - NAMES) / this.#view.scale;
  }

  /** Points for a sixteenth in the notes. */
  get scale() {
    return this.#view.scale;
  }

  /** Points for a sixteenth while the song flows. */
  get zoom() {
    return this.#camera.zoom.scale;
  }

  set zoom(scale) {
    const { zoom } = this.#camera;
    zoom.scale = clamp(scale, zoom.least, zoom.widest);
  }

  /** The middle of the notes. @returns {Point} */
  get middle() {
    const { x, y, width, height } = this.stage;
    return { x: x + NAMES + (width - NAMES) / 2, y: y + HEAD + (height - HEAD) / 2 };
  }

  /** Where a place is in the song below the notes. @param {number} place @returns {Point} */
  songPoint(place) {
    const { song } = this;
    return { x: song.x + 20 + place * this.#songScale, y: song.y + SONG.top + 42 };
  }

  /** The place at a point of the song below the notes. @param {number} x @returns {number} */
  songPlace(x) {
    return clamp((x - this.song.x - 20) / this.#songScale, 0, this.score.end - 1);
  }

  /** The bar of the tempo. @returns {Box} */
  get tempoBar() {
    if (!this.isWide) return { x: 20, y: this.song.y + SONG.height + 12 + 72, width: 400, height: 42 };
    return { x: 56, y: 28 + 98, width: 154, height: 36 };
  }

  /** The button that brings the original tempo back. @returns {Box} */
  get originalButton() {
    if (!this.isWide) return { x: 300, y: this.song.y + SONG.height + 12 + 21, width: 120, height: 30 };
    return { x: 56, y: 28 + 60, width: 104, height: 30 };
  }

  /** One level, with its name. @param {Part} part @returns {Box} */
  level(part) {
    const index = PARTS.indexOf(part);
    if (!this.isWide) {
      const width = (400 - 15 - 33 - 44) / 3;
      return { x: 20 + index * (width + 22), y: this.song.y + SONG.height + 12 + 114 + 8, width, height: 44 };
    }
    const open = { x: 56 + (index * 154) / 3, y: 180, width: 154 / 3, height: 200 };
    const shut = { x: 30.5 - 15.5 + index * 11, y: 324, width: 9, height: 30 + 24 };
    return {
      x: mix(shut.x, open.x, this.open),
      y: mix(shut.y, open.y, this.open),
      width: mix(shut.width, open.width, this.open),
      height: mix(shut.height, open.height, this.open),
    };
  }

  /**
   * Lets time go by and draws.
   * @param {number} seconds Infinity shows what is, without the way there
   * @param {'light' | 'dark'} look
   */
  show(seconds, look) {
    if (Number.isFinite(seconds)) this.practice.pass(seconds);
    this.#moveIsland(seconds);
    const { width } = this.stage;
    this.#view = this.#camera.follow(this.practice, width - NAMES - 4, seconds);
    const sign = this.practice.isPlaying ? 0 : 1;
    const step = seconds / (sign === 0 ? 0.16 : 0.26);
    this.#sign = sign > this.#sign ? Math.min(sign, this.#sign + step) : Math.max(sign, this.#sign - step);
    if (this.held) this.#held.part = this.held;
    this.#held.share = clamp(this.#held.share + (this.held ? seconds : -seconds) / 0.14, 0, 1);
    this.#draw(look);
  }

  /** The panel follows a spring, as in the app. @param {number} seconds */
  #moveIsland(seconds) {
    const target = this.isOpen ? 1 : 0;
    if (!Number.isFinite(seconds)) {
      this.open = target;
      this.#speed = 0;
      return;
    }
    const steps = Math.max(1, Math.ceil(seconds / 0.004));
    for (let step = 0; step < steps; step += 1) {
      const time = seconds / steps;
      this.#speed += (15.5 * 15.5 * (target - this.open) - 2 * 0.8 * 15.5 * this.#speed) * time;
      this.open += this.#speed * time;
    }
    if (Math.abs(target - this.open) < 0.0005 && Math.abs(this.#speed) < 0.005) this.open = target;
  }

  /** @param {'light' | 'dark'} look */
  #draw(look) {
    const context = this.#context;
    const colors = COLORS[look];
    const tints = this.score.tints.map((tint) => tint[look === 'light' ? 0 : 1]);
    context.globalAlpha = 1;
    context.fillStyle = colors.ground;
    context.fillRect(0, 0, this.size.width, this.size.height);
    this.#drawSongGround(colors);
    this.#drawNotes(colors, tints);
    this.#drawSong(colors, tints);
    if (this.isWide) this.#drawIsland(look);
    else this.#drawBelow(colors);
    this.#drawBack(colors);
    this.#drawBubble(colors);
    this.#drawFinger(colors);
    context.globalAlpha = 1;
  }

  /** @param {typeof COLORS.light} colors */
  #drawSongGround(colors) {
    const context = this.#context;
    const top = this.song.y - 14;
    const height = SONG.height + 28 + (this.isWide ? 14 : 0);
    const fill = context.createLinearGradient(0, top, 0, top + height);
    for (let step = 0; step <= 8; step += 1) {
      const share = step / 8;
      const color = `rgba(${colors.song},${(1 - Math.cos(Math.PI * share)) / 2})`;
      fill.addColorStop((share * 33) / height, color);
      fill.addColorStop(1 - (share * 42) / height, color);
    }
    context.fillStyle = fill;
    context.fillRect(0, top, this.size.width, height);
  }

  /** @param {typeof COLORS.light} colors @param {string[]} tints */
  #drawNotes(colors, tints) {
    const context = this.#context;
    const { x, y, width, height } = this.stage;
    const { scale, left } = this.#view;
    const { place } = this.practice;
    const loop = this.marking ?? this.practice.loop;
    const isWaiting = this.marking !== null;
    const start = this.x(0);
    const from = left * scale;
    const right = from + width - NAMES;
    const stick = this.x(place);
    context.save();
    context.beginPath();
    context.rect(x + 48, y, width - 48 + (this.isWide ? 4 : 0), height);
    context.clip();

    const view = { scale, left: from - 4, right, tints };
    /** @param {number} clipLeft @param {number} clipRight @param {() => void} draw */
    const between = (clipLeft, clipRight, draw) => {
      if (clipRight <= clipLeft) return;
      context.save();
      context.beginPath();
      context.rect(clipLeft, y, clipRight - clipLeft, height);
      context.clip();
      context.translate(start, y);
      draw();
      context.restore();
    };
    between(x, x + width + 4, () => this.#ground.draw(context, view));
    this.#drawSign(colors);
    between(x, stick, () => this.#hits.draw(context, { ...view, opacity: 0.38 }));
    between(stick, x + width + 4, () => this.#hits.draw(context, view));
    between(x, x + width + 4, () => {
      for (const sound of this.#sounds) {
        if (place >= sound.from && place < sound.to) sound.sheet.draw(context, { ...view, left: -Infinity, right: Infinity });
      }
    });
    if (loop && !isWaiting) {
      context.fillStyle = colors.ground;
      context.globalAlpha = 0.74;
      context.fillRect(x, y + LINE, this.x(loop.from) - 1 - x, height);
      context.fillRect(this.x(loop.to) + 1, y + LINE, x + width + 4 - this.x(loop.to), height);
    }
    context.globalAlpha = 1;
    context.fillStyle = colors.hairline;
    context.fillRect(x + 48, y + LINE - 0.5, width, 1);
    const { resting } = this.practice;
    if (resting && !isWaiting) {
      context.globalAlpha = 0.3;
      this.#line(this.x(resting.from), this.x(resting.to), y + LINE, colors.ink);
      context.globalAlpha = 1;
    }
    if (loop) this.#line(this.x(loop.from), this.x(loop.to), y + LINE, colors.ink);
    this.#stick(stick, y + 32, y + height, colors.ink);
    context.restore();
    context.save();
    context.translate(x, y);
    this.#names.draw(context, { scale, tints });
    context.restore();
  }

  /** @param {number} from @param {number} to @param {number} y @param {string} color */
  #line(from, to, y, color) {
    const context = this.#context;
    context.fillStyle = color;
    context.beginPath();
    context.roundRect(from, y - 1.5, Math.max(3, to - from), 3, 1.5);
    context.fill();
  }

  /** @param {number} x @param {number} top @param {number} bottom @param {string} color */
  #stick(x, top, bottom, color) {
    const context = this.#context;
    context.globalAlpha = 1;
    context.fillStyle = color;
    context.fillRect(x - 1, top + 4.2, 2, bottom - top - 4.2);
    context.beginPath();
    context.ellipse(x, top + 4.2, 2.7, 4.2, 0, 0, 2 * Math.PI);
    context.fill();
  }

  /** The play sign behind the notes. @param {typeof COLORS.light} colors */
  #drawSign(colors) {
    if (this.#sign === 0) return;
    const context = this.#context;
    const { x, y } = this.middle;
    const least = Math.min(this.stage.width - NAMES, this.stage.height - HEAD);
    const size = least * (this.isWide ? 0.3 : 0.22) * (1 + 0.12 * (1 - this.#sign));
    context.globalAlpha = 0.075 * this.#sign;
    context.fillStyle = colors.ink;
    const radius = 0.1 * size;
    context.beginPath();
    context.moveTo(x - 0.6 * size, y);
    context.arcTo(x - 0.6 * size, y - 0.86 * size, x + 0.9 * size, y, radius);
    context.arcTo(x + 0.9 * size, y, x - 0.6 * size, y + 0.86 * size, radius);
    context.arcTo(x - 0.6 * size, y + 0.86 * size, x - 0.6 * size, y, radius);
    context.closePath();
    context.fill();
  }

  /** @param {typeof COLORS.light} colors @param {string[]} tints */
  #drawSong(colors, tints) {
    const context = this.#context;
    const { song, practice } = this;
    const scale = this.#songScale;
    const height = this.isWide ? 85 : 99;
    const top = song.y + SONG.top;
    const start = song.x + 20;
    const { loop, place } = practice;
    /** @param {Range} part @param {() => void} draw */
    const within = (part, draw) => {
      context.save();
      context.beginPath();
      context.rect(start + part.from * scale, top, (part.to - part.from) * scale, height);
      context.clip();
      context.translate(start, top);
      draw();
      context.restore();
    };
    const all = { from: 0, to: this.score.end };
    within(all, () => {
      this.#songGround.draw(context, { scale, tints });
      this.#songHits.draw(context, { scale, tints, opacity: loop ? 0.42 : 0.6 });
    });
    const first = clamp(this.#view.left, 0, this.score.end);
    const last = clamp(this.#view.left + (this.stage.width - NAMES) / this.#view.scale, 0, this.score.end);
    const shown = loop ?? { from: this.practice.bar(first)[0], to: last >= this.score.end ? last : this.practice.bar(last)[1] };
    if (loop) {
      context.globalAlpha = 1;
      context.fillStyle = colors.loop;
      context.fillRect(start + loop.from * scale, top, (loop.to - loop.from) * scale, height);
    }
    within(shown, () => {
      if (loop) this.#loopGround.draw(context, { scale, tints });
      this.#songHits.draw(context, { scale, tints });
    });
    context.globalAlpha = 1;
    context.fillStyle = colors.ground;
    for (const [from] of this.score.sections.slice(1)) context.fillRect(start + from * scale - 1, top, 2, height);
    if (loop) this.#line(start + loop.from * scale, start + loop.to * scale, song.y + SONG.loop, colors.ink);
    this.#stick(start + place * scale, song.y, top + height + 4, colors.ink);
    this.#drawSectionNames(colors, start, scale, top + height + 17);
  }

  /** @param {typeof COLORS.light} colors @param {number} start @param {number} scale @param {number} y */
  #drawSectionNames(colors, start, scale, y) {
    const context = this.#context;
    const { place } = this.practice;
    const size = this.isWide ? 13 : 11.5;
    context.textAlign = 'left';
    context.textBaseline = 'alphabetic';
    for (const [from, to, name] of this.score.sections) {
      const isCurrent = place >= from && place < to;
      const left = start + from * scale + 5;
      const right = start + to * scale - 2;
      context.font = `${isCurrent ? 600 : 400} ${size}px ${FONT}`;
      context.fillStyle = isCurrent ? colors.ink : colors.muted;
      context.fillText(name, left, y);
      if (isCurrent) {
        const count = this.score.bars.filter(([bar]) => bar >= from && bar < to).length;
        const after = left + context.measureText(name).width + 7;
        const bar = `${this.practice.bar(place)[2]} / ${count}`;
        context.font = `400 12px ${FONT}`;
        context.fillStyle = colors.muted;
        if (after + context.measureText(bar).width < right) context.fillText(bar, after, y);
      }
    }
  }

  /** @param {typeof COLORS.light} colors */
  #drawBack(colors) {
    const context = this.#context;
    const { stage } = this;
    const x = this.isWide ? stage.x + 12 : 25;
    const y = this.isWide ? stage.y + 20 : 84;
    context.globalAlpha = 1;
    context.strokeStyle = colors.ink;
    context.lineWidth = 1.7;
    context.lineCap = 'round';
    context.lineJoin = 'round';
    context.beginPath();
    context.moveTo(x + 7.5, y - 7.5);
    context.lineTo(x, y);
    context.lineTo(x + 7.5, y + 7.5);
    context.stroke();
    if (this.isWide) return;
    context.font = `600 15px ${FONT}`;
    context.fillStyle = colors.ink;
    context.textAlign = 'left';
    context.fillText('Shed Warm-Up', 54, y + 5.5);
  }

  /** @param {'light' | 'dark'} look */
  #drawIsland(look) {
    const context = this.#context;
    const { open } = this;
    const box = {
      x: mix(13, 8, open), y: mix(159, 8, open), width: mix(35, 226, open), height: mix(122, 424, open),
    };
    const isOut = clamp(1 - open / 0.2, 0, 1);
    // Outside of the panel the small values are dark on the ground; inside they are light on black.
    this.#drawPanelValues(COLORS[look], isOut);
    context.save();
    context.globalAlpha = 1;
    context.beginPath();
    context.roundRect(box.x, box.y, box.width, box.height, mix(17.5, 47, open));
    context.fillStyle = '#000000';
    context.fill();
    if (look === 'dark') {
      context.strokeStyle = 'rgba(255,255,255,0.17)';
      context.lineWidth = 1;
      context.stroke();
    }
    context.clip();
    const content = clamp((open - 0.5) / 0.42, 0, 1);
    if (content > 0) this.#drawPanel(COLORS.dark, content);
    if (open > 0.02) this.#drawPanelValues(COLORS.dark, 0);
    context.restore();
  }

  /** The tempo and the levels, small beside the camera or large in the panel. @param {typeof COLORS.light} colors @param {number} unit */
  #drawPanelValues(colors, unit) {
    const context = this.#context;
    const { open, practice } = this;
    const scale = mix(0.44, 1, open);
    const text = this.#reading();
    context.textBaseline = 'alphabetic';
    context.textAlign = 'left';
    context.font = `500 50px ${FONT}`;
    context.letterSpacing = '-2.3px';
    const width = context.measureText(text.number).width - 2.3;
    context.save();
    context.translate(mix(30.5 - (width * 0.44) / 2, 56, open), mix(220 - 132, 28 + 25, open));
    context.scale(scale, scale);
    context.globalAlpha = text.opacity;
    context.fillStyle = colors.ink;
    context.fillText(text.number, 0, 18);
    context.restore();
    context.letterSpacing = '0px';
    if (unit > 0) {
      context.globalAlpha = 0.6 * unit;
      context.fillStyle = colors.ink;
      context.font = `600 10px ${FONT}`;
      context.textAlign = 'center';
      context.fillText('BPM', 30.5, 220 - 110);
      context.textAlign = 'left';
    }
    for (const part of PARTS) {
      const level = this.level(part);
      const length = level.height - 24;
      this.#upright(level.x + level.width / 2, level.y, length, part, colors);
    }
    context.globalAlpha = 1;
    void practice;
  }

  /** The number at the place of the tempo: the tempo, or the level that a finger holds. */
  #reading() {
    const { part, share } = this.#held;
    const isLevel = part !== null && part !== 'tempo';
    const shows = isLevel && share > 0.5;
    return {
      number: String(shows ? Math.round(this.practice.levels[part] * 100) : this.practice.tempo),
      unit: shows ? '%' : 'BPM',
      name: shows ? part : null,
      opacity: isLevel ? Math.abs(share * 2 - 1) : 1,
    };
  }

  /** How strong a control is while a finger holds another one. @param {Part | 'tempo'} part */
  #strength(part) {
    return this.#held.part === part || this.#held.part === null ? 1 : mix(1, 0.4, this.#held.share);
  }

  /** @param {Part} part */
  #thickness(part) {
    return this.#held.part === part ? mix(4, 10, this.#held.share) : 4;
  }

  /** @param {number} x @param {number} top @param {number} length @param {Part} part @param {typeof COLORS.light} colors */
  #upright(x, top, length, part, colors) {
    const context = this.#context;
    const strength = this.#strength(part);
    const isMuted = this.practice.isMuted[part];
    const thickness = this.#thickness(part);
    const filled = Math.max(thickness, length * this.practice.levels[part]);
    context.globalAlpha = strength;
    context.fillStyle = colors.faint;
    context.fillRect(x - 0.5, top, 1, length);
    context.globalAlpha = strength * (isMuted ? 0.5 : 1);
    context.fillStyle = isMuted ? colors.red : colors.ink;
    context.beginPath();
    context.roundRect(x - thickness / 2, top + length - filled, thickness, filled, thickness / 2);
    context.fill();
  }

  /** The panel without its numbers and bars. @param {typeof COLORS.light} colors @param {number} opacity */
  #drawPanel(colors, opacity) {
    const context = this.#context;
    const { practice } = this;
    const reading = this.#reading();
    context.globalAlpha = opacity * reading.opacity;
    context.font = `500 50px ${FONT}`;
    context.letterSpacing = '-2.3px';
    const width = context.measureText(reading.number).width;
    context.letterSpacing = '0px';
    context.font = `400 19px ${FONT}`;
    context.fillStyle = colors.muted;
    context.fillText(reading.unit, 56 + width + 3, 28 + 43);
    context.globalAlpha = opacity;
    this.#drawOriginal(colors, { x: 56, y: 28 + 60 + 15 }, 14, 'left', opacity);
    this.#drawTempoBar(colors, opacity);
    context.textAlign = 'center';
    for (const part of PARTS) {
      const level = this.level(part);
      this.#drawLevelName(part, level.x + level.width / 2, level.y + level.height - 7, 12.5, colors, opacity);
    }
    context.textAlign = 'left';
    const click = this.level('click');
    this.#drawMetronome(click.x + click.width / 2, 402, colors, opacity);
    context.globalAlpha = 0.4 * opacity;
    context.fillStyle = '#FFFFFF';
    context.beginPath();
    context.roundRect(222, 198, 4, 44, 2);
    context.fill();
    void practice;
  }

  /** @param {typeof COLORS.light} colors @param {Point} point @param {number} size @param {'left' | 'right'} side @param {number} opacity */
  #drawOriginal(colors, point, size, side, opacity) {
    const context = this.#context;
    const isOriginal = this.practice.speed === 1;
    const text = isOriginal ? 'Original' : `Original ${this.practice.original(this.practice.place)}`;
    const padding = isOriginal ? 1 : 13;
    context.globalAlpha = opacity * mix(1, 0.4, this.#held.share * (this.#held.part ? 1 : 0));
    context.font = `${isOriginal ? 400 : 500} ${size}px ${FONT}`;
    const width = context.measureText(text).width + 2 * padding;
    const left = side === 'left' ? point.x : point.x - width;
    context.fillStyle = isOriginal ? colors.muted : colors.ink;
    context.textAlign = 'left';
    context.fillText(text, left + padding, point.y + size * 0.36);
    if (isOriginal) return;
    context.strokeStyle = colors.rim;
    context.lineWidth = 1;
    context.beginPath();
    context.roundRect(left + 0.5, point.y - 14.5, width - 1, 29, 14.5);
    context.stroke();
  }

  /** @param {typeof COLORS.light} colors @param {number} opacity */
  #drawTempoBar(colors, opacity) {
    const context = this.#context;
    const { x, y, width, height } = this.tempoBar;
    const { speed } = this.practice;
    const middle = this.isWide ? y + height / 2 : y + 18;
    const thickness = this.#held.part === 'tempo' ? mix(4, 10, this.#held.share) : 4;
    const strength = opacity * this.#strength('tempo');
    context.globalAlpha = strength;
    context.fillStyle = colors.faint;
    context.fillRect(x, middle - 0.5, width, 1);
    context.fillStyle = colors.ink;
    context.beginPath();
    context.roundRect(x, middle - thickness / 2, Math.max(thickness, width * Practice.shareOfTempo(speed)), thickness, thickness / 2);
    context.fill();
    if (speed === 1) return;
    context.fillStyle = colors.muted;
    context.fillRect(x + width * Practice.shareOfTempo(1), middle - 7, 1, 14);
  }

  /** @param {Part} part @param {number} x @param {number} y @param {number} size @param {typeof COLORS.light} colors @param {number} opacity */
  #drawLevelName(part, x, y, size, colors, opacity) {
    const context = this.#context;
    const isMuted = this.practice.isMuted[part];
    context.globalAlpha = opacity * this.#strength(part) * (isMuted ? 0.6 : 1);
    context.font = `${isMuted ? 400 : 600} ${size}px ${FONT}`;
    context.fillStyle = isMuted ? colors.red : colors.ink;
    context.fillText(`${part.charAt(0).toUpperCase()}${part.slice(1)}`, x, y);
  }

  /** @param {number} x @param {number} y @param {typeof COLORS.light} colors @param {number} opacity */
  #drawMetronome(x, y, colors, opacity) {
    const context = this.#context;
    context.globalAlpha = opacity * mix(1, 0.4, this.#held.share);
    context.strokeStyle = colors.muted;
    context.lineWidth = 1.3;
    context.lineCap = 'round';
    context.lineJoin = 'round';
    context.beginPath();
    context.moveTo(x - 3.2, y - 9);
    context.lineTo(x + 3.2, y - 9);
    context.lineTo(x + 8, y + 9);
    context.lineTo(x - 8, y + 9);
    context.closePath();
    context.moveTo(x - 6.4, y + 4);
    context.lineTo(x + 6.4, y + 4);
    context.moveTo(x, y + 4);
    context.lineTo(x + 8.5, y - 7);
    context.stroke();
  }

  /** The tempo and the levels below the notes, and the edge of the screen. @param {typeof COLORS.light} colors */
  #drawBelow(colors) {
    const context = this.#context;
    const top = this.song.y + SONG.height + 12;
    const reading = this.#reading();
    context.textBaseline = 'alphabetic';
    context.textAlign = 'left';
    context.globalAlpha = reading.opacity;
    context.font = `500 68px ${FONT}`;
    context.letterSpacing = '-3.2px';
    context.fillStyle = colors.ink;
    context.fillText(reading.number, 18, top + 60);
    const width = context.measureText(reading.number).width;
    context.letterSpacing = '0px';
    context.font = `400 30px ${FONT}`;
    context.fillStyle = colors.muted;
    context.fillText(reading.unit, 18 + width + 5, top + 60);
    this.#drawOriginal(colors, { x: 420, y: top + 36 }, 15, 'right', 1);
    this.#drawTempoBar(colors, 1);
    context.textAlign = 'left';
    for (const part of PARTS) {
      const { x, y, width: length } = this.level(part);
      const strength = this.#strength(part);
      const isMuted = this.practice.isMuted[part];
      const thickness = this.#thickness(part);
      this.#drawLevelName(part, x, y + 17, 14, colors, 1);
      context.globalAlpha = strength;
      context.fillStyle = colors.faint;
      context.fillRect(x, y + 32.5, length, 1);
      context.globalAlpha = strength * (isMuted ? 0.5 : 1);
      context.fillStyle = isMuted ? colors.red : colors.ink;
      context.beginPath();
      context.roundRect(x, y + 33 - thickness / 2, Math.max(thickness, length * this.practice.levels[part]), thickness, thickness / 2);
      context.fill();
    }
    this.#drawMetronome(409, this.level('click').y + 22, colors, 1);
    this.#drawStatus(colors);
  }

  /** The camera and the time at the top of an upright screen. @param {typeof COLORS.light} colors */
  #drawStatus(colors) {
    const context = this.#context;
    context.globalAlpha = 1;
    context.fillStyle = '#000000';
    context.beginPath();
    context.roundRect(159, 14, 122, 35, 17.5);
    context.fill();
    context.fillStyle = colors.ink;
    context.font = `600 17px ${FONT}`;
    context.textAlign = 'center';
    context.fillText('9:41', 82, 38);
    context.textAlign = 'left';
    context.beginPath();
    context.roundRect(346, 25.5, 24, 12, 3.8);
    context.globalAlpha = 0.4;
    context.lineWidth = 1;
    context.strokeStyle = colors.ink;
    context.stroke();
    context.globalAlpha = 1;
    context.beginPath();
    context.roundRect(348, 27.5, 20, 8, 2.2);
    context.fill();
    context.fillStyle = colors.ink;
    context.beginPath();
    context.roundRect(150, 848, 140, 5, 2.5);
    context.fill();
  }

  /** How many bars a finger marks. @param {typeof COLORS.light} colors */
  #drawBubble(colors) {
    if (!this.marking) return;
    const context = this.#context;
    const { x, y } = this.finger.point;
    const count = this.score.bars.filter(([from]) => from >= (this.marking?.from ?? 0) && from < (this.marking?.to ?? 0)).length;
    const middle = { x: this.isWide ? Math.max(8, x - 116 - 30) + 58 : x, y: y + 26 + 58 };
    context.globalAlpha = 1;
    context.fillStyle = colors.ink;
    context.beginPath();
    context.arc(middle.x, middle.y, 58, 0, 2 * Math.PI);
    context.fill();
    context.fillStyle = colors.ground;
    context.textAlign = 'center';
    context.font = `600 40px ${FONT}`;
    context.fillText(String(count), middle.x, middle.y + 9);
    context.globalAlpha = 0.75;
    context.font = `400 13px ${FONT}`;
    context.fillText(count === 1 ? 'bar' : 'bars', middle.x, middle.y + 29);
    context.textAlign = 'left';
  }

  /** @param {typeof COLORS.light} colors */
  #drawFinger(colors) {
    const { point, presence, press } = this.finger;
    if (presence <= 0) return;
    const context = this.#context;
    const isOnPanel = this.isWide && this.open > 0.6 && point.x < 234;
    const color = isOnPanel ? COLORS.dark.touch : colors.touch;
    context.beginPath();
    context.arc(point.x, point.y, mix(24, 19, press), 0, 2 * Math.PI);
    context.globalAlpha = presence;
    context.fillStyle = `rgba(${color},${mix(0.1, 0.26, press)})`;
    context.fill();
    context.strokeStyle = `rgba(${color},${mix(0.35, 0.6, press)})`;
    context.lineWidth = 1.5;
    context.stroke();
    context.globalAlpha = 1;
  }
}
