/**
 * Practicing one song as in the app: what plays, what repeats, how fast and how loud. Places in the
 * song are counted in sixteenths. Nothing here draws or knows a finger.
 */

import { mix } from './sheet.js';

/** @typedef {{ from: number, to: number }} Range */
/** @typedef {'song' | 'drums' | 'click'} Part */
/** @typedef {Range & { kind: 'bars' | 'section' }} Loop */
/** @typedef {{ end: number, sections: [number, number, string][], bars: [number, number, number, number][] }} Song */

/** The parts of the sound, in the order of the app. */
export const PARTS = /** @type {const} */ (['song', 'drums', 'click']);

/** The tempo of the song, and of its faster section. */
const TEMPO = 112;
const FAST = { from: 384, to: 512, tempo: 126 };

/** The slowest and the fastest tempo, as a share of the original. */
const SLOWEST = 0.3;
const FASTEST = 1.2;

/** How long the view takes to go to another place, in seconds. */
const GLIDE = 0.32;

/** What the drummer practices. */
export class Practice {
  /** @param {Song} song */
  constructor(song) {
    this.song = song;
    this.place = 0;
    this.isPlaying = false;
    this.speed = 1;
    /** @type {Loop | null} */
    this.loop = null;
    /** Marked bars that do not repeat right now. @type {Loop | null} */
    this.resting = null;
    /** @type {Record<Part, number>} */
    this.levels = { song: 0.8, drums: 0.9, click: 0.55 };
    /** @type {Record<Part, boolean>} */
    this.isMuted = { song: false, drums: false, click: false };
  }

  /** @param {number} place @returns {number} the tempo that the song has there */
  original(place) {
    return place >= FAST.from && place < FAST.to ? FAST.tempo : TEMPO;
  }

  /** The tempo that the app shows. */
  get tempo() {
    return Math.round(this.original(this.place) * this.speed);
  }

  set tempo(tempo) {
    const original = this.original(this.place);
    this.speed = Math.min(Math.max(tempo, original * SLOWEST), original * FASTEST) / original;
  }

  /** Where a tempo lies between the slowest and the fastest, from 0 to 1. @param {number} speed */
  static shareOfTempo(speed) {
    return (speed - SLOWEST) / (FASTEST - SLOWEST);
  }

  /** The section at a place. @param {number} place */
  section(place) {
    const { sections } = this.song;
    return sections.find(([from, to]) => place >= from && place < to) ?? sections[0] ?? [0, 0, ''];
  }

  /** The bar at a place. @param {number} place */
  bar(place) {
    const { bars } = this.song;
    return bars.find(([from, to]) => place >= from && place < to) ?? bars[0] ?? [0, 0, 0, 0];
  }

  /** @param {Loop | null} loop */
  repeat(loop) {
    if (this.loop?.kind === 'bars') this.resting = this.loop;
    this.loop = loop;
    if (!loop) return;
    if (loop.kind === 'bars') this.resting = null;
    this.place = loop.from;
  }

  /** Turns the marked bars off, or on again. */
  touchBars() {
    this.repeat(this.loop?.kind === 'bars' ? null : this.resting);
  }

  /** Goes to the start of what plays. */
  restart() {
    this.place = this.loop?.from ?? 0;
    this.isPlaying = true;
  }

  /** Taps a section below the notes: it repeats, or the song goes on. @param {number} place */
  touchSection(place) {
    const [from, to] = this.section(place);
    const isOn = this.loop?.kind === 'section' && this.loop.from === from;
    this.repeat(isOn ? null : { from, to, kind: 'section' });
  }

  /** Lets time go by. @param {number} seconds */
  pass(seconds) {
    if (!this.isPlaying) return;
    this.place += (seconds * this.speed * this.original(this.place) * 4) / 60;
    const { from, to } = this.loop ?? { from: 0, to: this.song.end };
    if (this.place >= to) this.place = from + ((this.place - to) % (to - from));
  }
}

/** What of the song the view shows. It glides to another place and never jumps. */
export class Camera {
  /** @type {Range | null} */ #window = null;
  /** @type {Range | null} */ #start = null;
  #elapsed = GLIDE;
  #key = '';

  /**
   * @param {{ scale: number, least: number, widest: number, beat: number }} zoom points for a sixteenth
   *   while the song flows, at least and at most; `beat` is where the stick stands then, as a share of the width
   */
  constructor(zoom) {
    this.zoom = zoom;
  }

  /**
   * @param {Practice} practice
   * @param {number} width
   * @param {number} seconds how much time went by; Infinity shows the place at once
   * @returns {{ left: number, scale: number }} the first place in view, and points for a sixteenth
   */
  follow(practice, width, seconds) {
    const { loop, place } = practice;
    const target = this.#target(practice, width);
    const key = loop ? `${loop.kind} ${loop.from} ${loop.to}` : 'song';
    // The song flows on; what jumps is a new loop, or its start after its end.
    const last = this.#window;
    const hasJumped = last !== null && Math.abs(target.from - last.from) > 6 && loop?.kind !== 'bars';
    if (last && (key !== this.#key || (hasJumped && this.#elapsed >= GLIDE))) {
      this.#start = last;
      this.#elapsed = 0;
    }
    this.#key = key;
    this.#elapsed += seconds;
    const rest = Math.max(0, 1 - this.#elapsed / GLIDE) ** 3;
    const from = this.#start ? mix(target.from, this.#start.from, rest) : target.from;
    const to = this.#start ? mix(target.to, this.#start.to, rest) : target.to;
    if (rest === 0) this.#start = null;
    this.#window = { from, to };
    return { left: from, scale: width / (to - from) };
  }

  /** @param {Practice} practice @param {number} width @returns {Range} */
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
