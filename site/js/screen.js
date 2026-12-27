/**
 * The practice screen of the app: what is on it and where, in the points of an iPhone. On its side,
 * the tempo and the levels are behind the camera; upright, both are below the notes. All places and
 * sizes are those of the app.
 */

import { Camera } from './camera.js';
import { clamp, mix } from './numbers.js';
import { PARTS, Practice } from './practice.js';

/** @typedef {import('./practice.js').Part} Part */
/** @typedef {import('./practice.js').Range} Range */
/** @typedef {import('./practice.js').Song} Song */
/** @typedef {import('./camera.js').View} View */

/**
 * A point on the screen.
 *
 * @typedef {object} Point
 * @property {number} x from the left
 * @property {number} y from the top
 */

/** @typedef {Point & { width: number, height: number }} Box A rectangle on the screen. */

/** The names of the lines take this width in front of the notes. */
export const NAMES = 52;

/** The part above the notes that belongs to the bars that repeat. */
export const HEAD = 54;

/** The song below the notes: its height, and where its picture begins in it. */
export const SONG = { height: 138, top: 14, edge: 20 };

/** The bars of the levels are shorter than their boxes by this much, for the names below them. */
export const LEVEL_NAME = 24;

/** What moves the panel behind the camera: a spring with this frequency and damping. */
const SPRING = { frequency: 15.5, damping: 0.8, step: 0.004 };

/** How long the play sign takes to come and to go, in seconds. */
const SIGN = { comes: 0.26, goes: 0.16 };

/** How large the notes are, in points for a sixteenth, on an iPhone on its side and on an upright one. */
const ZOOMS = {
  wide: { scale: 10.5, least: 7, widest: 17, beat: 0.3 },
  upright: { scale: 7, least: 5, widest: 12, beat: 0.3 },
};

/** How long the other controls take to grow pale, in seconds. */
const PALE = 0.14;

/** The practice screen. */
export class Screen {
  /** Whether the iPhone lies on its side. */
  isWide;

  /** The size of the screen, in points. */
  size;

  /** What plays. */
  practice;

  /**
   * The finger that the show moves: where it is, and how much of it is there and how hard it presses,
   * both from 0 to 1.
   *
   * @type {{ point: Point, presence: number, press: number }}
   */
  finger = { point: { x: 0, y: 0 }, presence: 0, press: 0 };

  /**
   * The bars that a finger marks right now.
   *
   * @type {Range | null}
   */
  marking = null;

  /** Whether the panel behind the camera is to be open. */
  isOpen = false;

  /** How far the panel is open, from 0 to 1 and a little beyond. */
  open = 0;

  /**
   * What a finger holds.
   *
   * @type {Part | 'tempo' | null}
   */
  held = null;

  /**
   * What a finger held last, and how much the screen shows it, from 0 to 1.
   *
   * @type {{ part: Part | 'tempo' | null, share: number }}
   */
  hold = { part: null, share: 0 };

  /** How much of the play sign shows, from 0 to 1. */
  sign = 1;

  /**
   * The part of the song in the notes.
   *
   * @type {View}
   */
  view = { left: 0, scale: 1 };

  /** @type {Camera} */
  #camera;

  #speed = 0;

  /**
   * Shows the start of a song.
   *
   * @param {Song} song what to practice
   * @param {{ isWide: boolean }} shape whether the iPhone lies on its side
   */
  constructor(song, { isWide }) {
    this.isWide = isWide;
    this.size = isWide ? { width: 956, height: 440 } : { width: 440, height: 860 };
    this.practice = new Practice(song);
    this.#camera = new Camera({ ...(isWide ? ZOOMS.wide : ZOOMS.upright) });
  }

  /**
   * The notes, with the names of their lines.
   *
   * @returns {Box} where they are
   */
  get stage() {
    if (!this.isWide) {
      return { x: 20, y: 104, width: 420, height: 380 };
    }
    const left = Math.round(mix(62, 242, this.open) * 2) / 2;
    return { x: left, y: 14, width: 926 - left, height: 288 };
  }

  /**
   * The song below the notes.
   *
   * @returns {Box} where it is
   */
  get song() {
    const { x, y, width, height } = this.stage;
    const top = y + height;
    return this.isWide
      ? { x, y: top, width, height: SONG.height }
      : { x: 0, y: top, width: this.size.width, height: SONG.height };
  }

  /**
   * The way back to the library.
   *
   * @returns {Box} where its sign is
   */
  get back() {
    const { x, y } = this.isWide ? this.stage : { x: 13, y: 64 };
    return { x: x + 12, y: y + 12.5, width: 7.5, height: 15 };
  }

  /**
   * The middle of the notes.
   *
   * @returns {Point} where it is
   */
  get middle() {
    const { x, y, width, height } = this.stage;
    return { x: x + NAMES + (width - NAMES) / 2, y: y + HEAD + (height - HEAD) / 2 };
  }

  /**
   * The bar of the tempo, with the space around it that a finger can take.
   *
   * @returns {Box} where it is
   */
  get tempoBar() {
    return this.isWide
      ? { x: 56, y: 126, width: 154, height: 36 }
      : { x: 20, y: this.below + 72, width: 400, height: 42 };
  }

  /**
   * The metronome, which opens the settings of the click.
   *
   * @returns {Box} where it is
   */
  get metronome() {
    const { x, y, width } = this.level('click');
    const middle = this.isWide ? { x: x + width / 2, y: 402 } : { x: 409, y: y + 22 };
    return { x: middle.x - 8, y: middle.y - 9, width: 16, height: 18 };
  }

  /**
   * The edge below the song, where the controls of an upright iPhone begin.
   *
   * @returns {number} its distance from the top
   */
  get below() {
    return this.song.y + SONG.height + 12;
  }

  /**
   * How large the song below the notes is.
   *
   * @returns {number} points for a sixteenth
   */
  get songScale() {
    return (this.song.width - 2 * SONG.edge) / this.practice.song.end;
  }

  /**
   * How large the notes are while the song flows.
   *
   * @returns {number} points for a sixteenth
   */
  get zoom() {
    return this.#camera.zoom.scale;
  }

  set zoom(scale) {
    const { zoom } = this.#camera;
    zoom.scale = clamp(scale, zoom.least, zoom.widest);
  }

  /**
   * Where a place of the song is in the notes.
   *
   * @param {number} place a place in the song
   * @returns {number} its distance from the left
   */
  x(place) {
    return this.stage.x + NAMES + (place - this.view.left) * this.view.scale;
  }

  /**
   * The place of the song at a point of the notes.
   *
   * @param {number} x the distance of the point from the left
   * @returns {number} the sixteenth there
   */
  place(x) {
    return this.view.left + (x - this.stage.x - NAMES) / this.view.scale;
  }

  /**
   * Where a place is in the song below the notes.
   *
   * @param {number} place a place in the song
   * @returns {Point} the point, in the middle of the picture
   */
  songPoint(place) {
    const { x, y } = this.song;
    return { x: x + SONG.edge + place * this.songScale, y: y + SONG.top + 42 };
  }

  /**
   * The place at a point of the song below the notes.
   *
   * @param {number} x the distance of the point from the left
   * @returns {number} the sixteenth there
   */
  songPlace(x) {
    return clamp((x - this.song.x - SONG.edge) / this.songScale, 0, this.practice.song.end - 1);
  }

  /**
   * One level, with its name.
   *
   * @param {Part} part the part of the sound
   * @returns {Box} where it is
   */
  level(part) {
    const index = PARTS.indexOf(part);
    if (!this.isWide) {
      const width = 308 / 3;
      return { x: 20 + index * (width + 22), y: this.below + 122, width, height: 44 };
    }
    const width = 154 / 3;
    return {
      x: mix(15 + index * 11, 56 + index * width, this.open),
      y: mix(324, 180, this.open),
      width: mix(9, width, this.open),
      height: mix(30 + LEVEL_NAME, 200, this.open),
    };
  }

  /**
   * How strong a control is: pale while a finger holds another one.
   *
   * @param {Part | 'tempo'} part the control
   * @returns {number} its opacity
   */
  strength(part) {
    const { part: heldPart, share } = this.hold;
    return heldPart === part || heldPart === null ? 1 : mix(1, 0.4, share);
  }

  /**
   * How thick the bar of a control is: thicker while a finger holds it.
   *
   * @param {Part | 'tempo'} part the control
   * @returns {number} its thickness, in points
   */
  thickness(part) {
    return this.hold.part === part ? mix(4, 10, this.hold.share) : 4;
  }

  /** Brings the song and the size of the notes back to how they were at first. */
  reset() {
    this.practice = new Practice(this.practice.song);
    this.zoom = (this.isWide ? ZOOMS.wide : ZOOMS.upright).scale;
  }

  /**
   * Lets time go by.
   *
   * @param {number} seconds how much; Infinity shows what is, without the way there
   */
  pass(seconds) {
    if (Number.isFinite(seconds)) {
      this.practice.pass(seconds);
    }
    this.#movePanel(seconds);
    this.view = this.#camera.follow(this.practice, this.stage.width - NAMES - 4, seconds);
    this.sign = this.practice.isPlaying
      ? Math.max(0, this.sign - seconds / SIGN.goes)
      : Math.min(1, this.sign + seconds / SIGN.comes);
    const way = seconds / PALE;
    this.hold = {
      part: this.held ?? this.hold.part,
      share: clamp(this.hold.share + (this.held === null ? -way : way), 0, 1),
    };
  }

  /**
   * Lets the panel follow its spring, as in the app.
   *
   * @param {number} seconds how much time goes by
   */
  #movePanel(seconds) {
    const target = this.isOpen ? 1 : 0;
    if (!Number.isFinite(seconds)) {
      this.open = target;
      this.#speed = 0;
      return;
    }
    const steps = Math.max(1, Math.ceil(seconds / SPRING.step));
    const time = seconds / steps;
    const { frequency, damping } = SPRING;
    for (let step = 0; step < steps; step += 1) {
      const pull =
        frequency * frequency * (target - this.open) - 2 * damping * frequency * this.#speed;
      this.#speed += pull * time;
      this.open += this.#speed * time;
    }
    if (Math.abs(target - this.open) < 0.0005 && Math.abs(this.#speed) < 0.005) {
      this.open = target;
    }
  }
}
