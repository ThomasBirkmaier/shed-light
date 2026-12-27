/** Puts the app into the page: the show runs by itself, and a touch of the phone takes over. */

import { App } from './app.js';
import { Hand } from './hand.js';
import { isScore } from './notes.js';
import { Screen } from './screen.js';
import { STEPS, Show } from './show.js';

/** @typedef {import('./notes.js').Score} Score */
/** @typedef {import('./pen.js').Look} Look */

/** The longest time that one picture stands for, in seconds: a pause of the browser is no jump. */
const LONGEST_FRAME = 0.05;

/** The time between two pictures while a step is skipped to its still, in seconds. */
const SHORT_FRAME = 1 / 60;

/** More pixels than this for each point cost time and nobody sees them. */
const SHARPEST = 3;

/** Whether the page is dark. */
const isDark = matchMedia('(prefers-color-scheme: dark)');

/** Whether there is only room for an upright iPhone. */
const isNarrow = matchMedia('(max-width: 759px)');

/** Whether the visitor wants no motion. */
const isStill = matchMedia('(prefers-reduced-motion: reduce)');

/**
 * Finds a part of the page.
 *
 * @template {Element} T the kind of the part
 * @param {string} id its name
 * @param {new () => T} kind what it is
 * @returns {T} the part
 * @throws {TypeError} if the page has no such part
 */
function find(id, kind) {
  const element = document.getElementById(id);
  if (!(element instanceof kind)) {
    throw new TypeError(`The page has no ${id}`);
  }
  return element;
}

/** The phone on the page. */
class Phone {
  /** @type {CanvasRenderingContext2D} */
  #context;

  /** @type {Score} */
  #score;

  /** @type {App} */
  #app;

  /** @type {Screen} */
  #screen;

  /** @type {Show} */
  #show;

  /** @type {HTMLInputElement[]} */
  #steps = [...document.querySelectorAll('input')].filter(({ name }) => name === 'step');

  #pause = find('pause', HTMLButtonElement);

  #isPaused = isStill.matches;

  #isSeen = true;

  #last = 0;

  #request = 0;

  /**
   * Takes a canvas and a song.
   *
   * @param {CanvasRenderingContext2D} context the canvas
   * @param {Score} score the song as the app drew it
   */
  constructor(context, score) {
    const shape = { isWide: !isNarrow.matches };
    this.#context = context;
    this.#score = score;
    this.#app = new App(context, score, shape);
    this.#screen = new Screen(score, shape);
    this.#show = this.#makeShow();
  }

  /** Shows the step that the visitor chose, or else the first one, and listens to the visitor. */
  start() {
    const { canvas } = this.#context;
    this.#go(this.#steps.findIndex(({ checked }) => checked));
    this.#fit();
    this.#setPaused(this.#isPaused);
    new Hand(
      canvas,
      () => this.#screen,
      () => {
        this.#show.stop();
        if (this.#isPaused) {
          // What stands still plays with a tap, whatever the show did there.
          this.#screen.practice.isPlaying = false;
          this.#setPaused(false);
        }
      },
    ).listen();
    for (const [index, input] of this.#steps.entries()) {
      // The arrow keys click as well, and so does the step that is chosen already: it begins again.
      input.addEventListener('click', () => {
        this.#go(index);
      });
    }
    this.#pause.addEventListener('click', () => {
      this.#setPaused(!this.#isPaused);
    });
    isNarrow.addEventListener('change', () => {
      this.#turn();
    });
    isDark.addEventListener('change', () => {
      this.#draw(0);
    });
    document.addEventListener('visibilitychange', () => {
      this.#run();
    });
    new ResizeObserver(() => {
      this.#fit();
    }).observe(canvas);
    this.#watchSharpness();
    new IntersectionObserver((entries) => {
      this.#isSeen = entries.some(({ isIntersecting }) => isIntersecting);
      this.#run();
    }).observe(canvas);
  }

  /**
   * Makes a show that also chooses its step on the page.
   *
   * @returns {Show} the show, which `go` begins
   */
  #makeShow() {
    return new Show(this.#screen, (index) => {
      const input = this.#steps[index];
      if (input) {
        input.checked = true;
      }
    });
  }

  /** Draws anew when the window comes to a display with more or fewer pixels for each point. */
  #watchSharpness() {
    matchMedia(`(resolution: ${devicePixelRatio}dppx)`).addEventListener(
      'change',
      () => {
        this.#fit();
        this.#watchSharpness();
      },
      { once: true },
    );
  }

  /**
   * Lays the iPhone on its side or stands it up, as the window has room. What a visitor set stays.
   */
  #turn() {
    const { index, isRunning } = this.#show;
    const { practice } = this.#screen;
    const shape = { isWide: !isNarrow.matches };
    this.#app = new App(this.#context, this.#score, shape);
    this.#screen = new Screen(this.#score, shape);
    this.#show = this.#makeShow();
    if (isRunning) {
      this.#go(index);
    } else {
      this.#screen.practice = practice;
      this.#draw(Infinity);
    }
    this.#fit();
  }

  /**
   * Goes to a step. Without motion, it shows the moment that says most.
   *
   * @param {number} index the place of the step
   */
  #go(index) {
    this.#show.go(index);
    this.#draw(Infinity);
    if (this.#isPaused) {
      const still = STEPS[index]?.still ?? 0;
      for (let time = 0; time < still; time += SHORT_FRAME) {
        this.#show.pass(SHORT_FRAME);
        this.#screen.pass(SHORT_FRAME);
      }
      this.#draw(0);
    }
  }

  /**
   * Holds the show, or lets it go on.
   *
   * @param {boolean} isPaused whether to hold it
   */
  #setPaused(isPaused) {
    this.#isPaused = isPaused;
    this.#pause.textContent = isPaused ? 'Play' : 'Pause';
    this.#run();
  }

  /** Draws one picture after the other while somebody can see them. */
  #run() {
    cancelAnimationFrame(this.#request);
    this.#last = 0;
    if (this.#isSeen && !document.hidden && !this.#isPaused) {
      this.#wait();
    } else {
      this.#draw(0);
    }
  }

  /** Waits for the next picture and draws it. */
  #wait() {
    this.#request = requestAnimationFrame((time) => {
      const seconds = this.#last === 0 ? 0 : (time - this.#last) / 1000;
      this.#last = time;
      const step = Math.min(seconds, LONGEST_FRAME);
      this.#show.pass(step);
      this.#draw(step);
      this.#wait();
    });
  }

  /**
   * Lets time go by on the screen and draws it.
   *
   * @param {number} seconds how much time went by
   */
  #draw(seconds) {
    this.#screen.pass(seconds);
    this.#app.draw(this.#screen, isDark.matches ? 'dark' : 'light');
  }

  /** Gives the canvas as many pixels as it takes on the display. */
  #fit() {
    const { canvas } = this.#context;
    const { width, height } = this.#screen.size;
    canvas.width = Math.round(canvas.clientWidth * Math.min(devicePixelRatio, SHARPEST));
    canvas.height = Math.round((canvas.width * height) / width);
    const scale = canvas.width / width;
    this.#context.setTransform(scale, 0, 0, scale, 0, 0);
    this.#draw(0);
  }
}

/** Puts the phone into the page. Without the song or a canvas, the picture of the app stays. */
async function begin() {
  const canvas = find('screen', HTMLCanvasElement);
  const context = canvas.getContext('2d');
  const response = await fetch('data/song.json').catch(() => null);
  /** @type {unknown} */
  const score = response?.ok === true ? await response.json() : null;
  if (context !== null && isScore(score)) {
    canvas.hidden = false;
    find('picture', HTMLPictureElement).hidden = true;
    find('hint', HTMLParagraphElement).hidden = false;
    new Phone(context, score).start();
  }
}

await begin();
