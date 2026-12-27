/** Puts the app into the page: the show runs by itself, and a touch of the phone takes over. */

import { Screen } from './app.js';
import { Hand } from './hand.js';
import { STEPS, Show } from './show.js';

/** @template {Element} T @param {string} id @param {new () => T} kind @returns {T} */
const find = (id, kind) => {
  const element = document.getElementById(id);
  if (!(element instanceof kind)) throw new Error(`The page has no ${id}`);
  return element;
};

const canvas = find('screen', HTMLCanvasElement);
const phone = find('phone', HTMLDivElement);
const hint = find('hint', HTMLParagraphElement);
const pause = find('pause', HTMLButtonElement);
const steps = [...document.querySelectorAll('input[name="step"]')].filter((input) => input instanceof HTMLInputElement);

const isNarrow = matchMedia('(max-width: 759px)');
const isStill = matchMedia('(prefers-reduced-motion: reduce)');

/** The longest time that one picture stands for, so that a pause of the browser is no jump. */
const LONGEST_FRAME = 0.05;

/** @returns {'light' | 'dark'} the look that the style sheet chose */
const look = () => (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');

/** @param {import('./app.js').Score} score */
const start = (score) => {
  const context = canvas.getContext('2d');
  if (!context) return;
  /** @type {Screen} */ let screen;
  /** @type {Show} */ let show;
  let isPaused = false;
  let isSeen = true;
  let last = 0;
  let request = 0;

  /** @param {number} time */
  const frame = (time) => {
    const seconds = last === 0 ? 0 : Math.min((time - last) / 1000, LONGEST_FRAME);
    last = time;
    show.pass(seconds);
    screen.show(seconds, look());
    request = requestAnimationFrame(frame);
  };

  const run = () => {
    cancelAnimationFrame(request);
    last = 0;
    if (isSeen && !document.hidden && !isPaused) request = requestAnimationFrame(frame);
    else screen.show(0, look());
  };

  const fit = () => {
    const width = canvas.clientWidth * Math.min(devicePixelRatio, 3);
    canvas.width = Math.round(width);
    canvas.height = Math.round((width * screen.size.height) / screen.size.width);
    const scale = canvas.width / screen.size.width;
    context.setTransform(scale, 0, 0, scale, 0, 0);
    screen.show(0, look());
  };

  /** Shows the moment of a step that says most, for those who want no motion. @param {number} index */
  const showStill = (index) => {
    show.go(index);
    screen.show(Infinity, look());
    for (let time = 0; time < (STEPS[index]?.still ?? 0); time += 1 / 60) {
      show.pass(1 / 60);
      screen.show(1 / 60, look());
    }
  };

  const setPaused = (/** @type {boolean} */ value) => {
    isPaused = value;
    pause.textContent = value ? 'Play' : 'Pause';
    run();
  };

  const build = () => {
    const index = show?.index ?? 0;
    screen = new Screen(context, score, { isWide: !isNarrow.matches });
    show = new Show(screen, (step) => {
      const input = steps[step];
      if (input) input.checked = true;
    });
    if (isPaused) {
      showStill(index);
    } else {
      show.go(index);
      screen.show(Infinity, look());
    }
    fit();
  };

  isPaused = isStill.matches;
  canvas.hidden = false;
  phone.querySelector('picture')?.toggleAttribute('hidden', true);
  hint.hidden = false;
  build();
  setPaused(isPaused);

  new Hand(canvas, () => screen, () => {
    show.stop();
    if (isPaused) setPaused(false);
  });
  for (const [index, input] of steps.entries()) {
    input.addEventListener('change', () => {
      if (isPaused) {
        showStill(index);
      } else {
        show.go(index);
      }
    });
  }
  pause.addEventListener('click', () => setPaused(!isPaused));
  isNarrow.addEventListener('change', build);
  matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => screen.show(0, look()));
  document.addEventListener('visibilitychange', run);
  new ResizeObserver(fit).observe(canvas);
  new IntersectionObserver(([entry]) => {
    isSeen = entry?.isIntersecting ?? true;
    run();
  }).observe(canvas);
};

const response = await fetch('data/song.json');
if (response.ok) start(await response.json());
