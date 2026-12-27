/**
 * Practicing one song as in the app: what plays, what repeats, how fast and how loud. Places in the
 * song are counted in sixteenths. Nothing here draws or knows a finger.
 */

import { Loops } from './loops.js';
import { clamp } from './numbers.js';

/** @typedef {import('./loops.js').Resting} Resting */

/**
 * A part of the song.
 *
 * @typedef {object} Range
 * @property {number} from its first place
 * @property {number} to the first place after it
 */

/** @typedef {'song' | 'drums' | 'click'} Part A part of the sound with a level of its own. */

/** @typedef {Range & { kind: 'bars' | 'section' }} Loop What repeats: marked bars or a section. */

/**
 * The song itself.
 *
 * @typedef {object} Song
 * @property {number} end the first place after the song
 * @property {[from: number, to: number, name: string][]} sections its sections
 * @property {[from: number, to: number, number: number, beats: number][]} bars its bars, each with its number in the section and its beats
 */

/**
 * The parts of the sound, in the order of the app.
 *
 * @type {readonly Part[]}
 */
export const PARTS = ['song', 'drums', 'click'];

/** The tempo of the song, in quarters a minute. */
const TEMPO = 112;

/** The section of the song that is faster. */
const FAST = { from: 384, to: 512, tempo: 126 };

/** The slowest tempo, as a share of the original. */
const SLOWEST = 0.3;

/** The fastest tempo, as a share of the original. */
const FASTEST = 1.2;

/**
 * The tempo that the song has at a place, before the drummer changes it.
 *
 * @param {number} place a place in the song
 * @returns {number} quarters a minute
 */
export function originalTempo(place) {
  return place >= FAST.from && place < FAST.to ? FAST.tempo : TEMPO;
}

/**
 * Where a tempo lies between the slowest and the fastest.
 *
 * @param {number} speed the tempo, as a share of the original
 * @returns {number} from 0 for the slowest to 1 for the fastest
 */
export function shareOfTempo(speed) {
  return (speed - SLOWEST) / (FASTEST - SLOWEST);
}

/** What the drummer practices. */
export class Practice {
  /** @type {Song} */
  song;

  /** The place that plays, or that plays next. */
  place = 0;

  /** Whether the song plays. */
  isPlaying = false;

  /** The tempo, as a share of the original. */
  speed = 1;

  /**
   * How loud each part is, from 0 to 1.
   *
   * @type {Record<Part, number>}
   */
  levels = { song: 0.8, drums: 0.9, click: 0.55 };

  /**
   * Which parts are silent.
   *
   * @type {Record<Part, boolean>}
   */
  isMuted = { song: false, drums: false, click: false };

  /** What can repeat. */
  #loops = new Loops();

  /**
   * Begins at the start of a song.
   *
   * @param {Song} song what to practice
   */
  constructor(song) {
    this.song = song;
  }

  /**
   * What repeats.
   *
   * @returns {Loop | null} its place, or nothing while the whole song plays
   */
  get loop() {
    return this.#loops.now;
  }

  /**
   * What a touch can bring back.
   *
   * @returns {Resting[]} the parts of the song that rest
   */
  get resting() {
    return this.#loops.resting;
  }

  /**
   * The tempo that the app shows, in quarters a minute.
   *
   * @returns {number} a whole number
   */
  get tempo() {
    return Math.round(originalTempo(this.place) * this.speed);
  }

  set tempo(tempo) {
    this.speed = clamp(tempo / originalTempo(this.place), SLOWEST, FASTEST);
  }

  /**
   * The section at a place.
   *
   * @param {number} place a place in the song
   * @returns {Song['sections'][number]} its first place, the first one after it, and its name
   */
  section(place) {
    const { sections } = this.song;
    return sections.find(([from, to]) => place >= from && place < to) ?? sections[0] ?? [0, 0, ''];
  }

  /**
   * The bar at a place. Outside of the song, it is the nearest one.
   *
   * @param {number} place a place in the song
   * @returns {Song['bars'][number]} its places, its number in the section and its beats
   */
  bar(place) {
    const { bars } = this.song;
    return bars.find(([, to]) => place < to) ?? bars.at(-1) ?? [0, 0, 0, 0];
  }

  /**
   * Marks bars, which then repeat. Without music, they wait at their start.
   *
   * @param {Range} bars where they begin and end
   */
  mark(bars) {
    this.#loops.mark(bars);
    if (this.isPlaying) {
      this.#follow();
    } else {
      this.place = bars.from;
    }
  }

  /**
   * Lets go of what repeats or brings it back. Without anything to bring back, the song goes on at
   * the bar of the place.
   *
   * @param {number} place a place in the song
   */
  touchBars(place) {
    if (this.#loops.toggle(place)) {
      this.#follow();
    } else {
      [this.place] = this.bar(place);
    }
  }

  /**
   * Repeats the section at a place, or lets go of it if it repeats already.
   *
   * @param {number} place a place in the song
   */
  touchSection(place) {
    const [from, to] = this.section(place);
    this.#loops.touchSection({ from, to });
    this.#follow();
  }

  /** Plays from the start of what repeats, or from the start of the song. */
  restart() {
    this.place = this.loop?.from ?? 0;
    this.isPlaying = true;
  }

  /**
   * Lets time go by.
   *
   * @param {number} seconds how much
   */
  pass(seconds) {
    if (!this.isPlaying) {
      return;
    }
    this.place += (seconds * this.speed * originalTempo(this.place) * 4) / 60;
    const { from, to } = this.loop ?? { from: 0, to: this.song.end };
    if (this.place >= to) {
      this.place = from + ((this.place - to) % (to - from));
    }
  }

  /** Goes to the start of what repeats, unless the music is in it already. */
  #follow() {
    const { loop } = this;
    if (loop && (this.place < loop.from || this.place >= loop.to)) {
      this.place = loop.from;
    }
  }
}
