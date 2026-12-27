/**
 * What can repeat in a song, as in the app: the bars that the drummer marked, and a section. A
 * section that is on repeats, else marked bars that are on, else nothing but the whole song.
 * Whatever is off stays, so that a touch can bring it back.
 */

/** @typedef {import('./practice.js').Range} Range */
/** @typedef {import('./practice.js').Loop} Loop */

/** @typedef {Range & { isOn: boolean }} Kept A part of the song that can repeat. */

/**
 * A part of the song that does not repeat now.
 *
 * @typedef {Range & { isWaiting: boolean, isLifted: boolean }} Resting
 */

/**
 * Tells whether two parts of the song share a place.
 *
 * @param {Range} first a part
 * @param {Range} second another one
 * @returns {boolean} whether they do
 */
function overlap(first, second) {
  return first.from < second.to && second.from < first.to;
}

/** The marked bars and the section of one song. */
export class Loops {
  /**
   * The bars that the drummer marked.
   *
   * @type {Kept | null}
   */
  #marked = null;

  /**
   * The section that the drummer chose.
   *
   * @type {Kept | null}
   */
  #section = null;

  /** Whether the section was the last of the two that repeated. */
  #isSectionLast = false;

  /**
   * What repeats now.
   *
   * @returns {Loop | null} its place, or nothing while the whole song plays
   */
  get now() {
    if (this.#section?.isOn === true) {
      return { from: this.#section.from, to: this.#section.to, kind: 'section' };
    }
    if (this.#marked?.isOn === true) {
      return { from: this.#marked.from, to: this.#marked.to, kind: 'bars' };
    }
    return null;
  }

  /**
   * What a touch can bring back. Marked bars wait while a section repeats, and lie higher if they
   * are a part of it.
   *
   * @returns {Resting[]} the marked bars and the last section, as far as they rest
   */
  get resting() {
    const { now } = this;
    /** @type {Resting[]} */
    const resting = [];
    if (this.#marked && now?.kind !== 'bars') {
      const { from, to, isOn } = this.#marked;
      resting.push({
        from,
        to,
        isWaiting: isOn,
        isLifted: now !== null && overlap(now, { from, to }),
      });
    }
    const section = this.#restingSection;
    if (section) {
      resting.push({ from: section.from, to: section.to, isWaiting: false, isLifted: false });
    }
    return resting;
  }

  /**
   * The section that comes back with a touch, or nothing.
   *
   * @returns {Kept | null} the section, unless the marked bars are a part of it
   */
  get #restingSection() {
    const section = this.#section;
    if (this.now || !section || !this.#isSectionLast) {
      return null;
    }
    return this.#marked && overlap(this.#marked, section) ? null : section;
  }

  /**
   * Marks bars, which then repeat.
   *
   * @param {Range} bars where they begin and end
   */
  mark({ from, to }) {
    this.#marked = { from, to, isOn: true };
    this.#repeatBars();
  }

  /**
   * Repeats a section, or lets go of it if it repeats already. Marked bars that are on wait, but go
   * off if they lie elsewhere.
   *
   * @param {Range} section where it begins and ends
   */
  touchSection({ from, to }) {
    if (this.#section?.isOn === true && this.#section.from === from) {
      this.release();
      return;
    }
    this.#section = { from, to, isOn: true };
    this.#isSectionLast = true;
    if (this.#marked && !overlap(this.#marked, this.#section)) {
      this.#marked.isOn = false;
    }
  }

  /** Lets go of what repeats. After a section, marked bars that wait repeat again. */
  release() {
    if (this.#section?.isOn === true && this.#marked?.isOn === true) {
      this.#repeatBars();
      return;
    }
    for (const kept of [this.#section, this.#marked]) {
      if (kept) {
        kept.isOn = false;
      }
    }
  }

  /**
   * Lets go of what repeats or brings it back, for a tap above the notes.
   *
   * @param {number} place the place in the song that was touched
   * @returns {boolean} whether there was anything to change
   */
  toggle(place) {
    const { now } = this;
    const marked = this.#marked;
    const isMarked = marked !== null && place >= marked.from && place < marked.to;
    const section = this.#restingSection;
    if (now?.kind === 'section' && marked && (isMarked || overlap(marked, now))) {
      this.#repeatBars();
    } else if (now) {
      this.release();
    } else if (marked && (isMarked || !section)) {
      this.#repeatBars();
    } else if (section) {
      section.isOn = true;
    } else {
      return false;
    }
    return true;
  }

  /** Repeats the marked bars again. */
  #repeatBars() {
    if (this.#marked) {
      this.#marked.isOn = true;
    }
    if (this.#section) {
      this.#section.isOn = false;
    }
    this.#isSectionLast = false;
  }
}
