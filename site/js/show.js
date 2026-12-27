/**
 * Shows how a fill is practiced: one step after the other, each with the touches that a drummer makes.
 * A step begins from a state of its own, so that a visitor can go to any of them.
 */

import { mix } from './sheet.js';

/** @typedef {import('./app.js').Screen} Screen */
/** @typedef {import('./app.js').Point} Point */
/** @typedef {Generator<undefined, void, number>} Act Each call gives the seconds that went by. */
/**
 * @typedef {object} Step
 * @property {number} still the second that says most about the step
 * @property {(screen: Screen) => void} begin
 * @property {(screen: Screen) => Act} run
 */

/** The fill, with the bar before it. */
const FILL = { from: 160, to: 192 };
/** The section around it. */
const VERSE = { from: 64, to: 192 };
const SLOW = 80;
/** From here, both bars are in sight. */
const BEFORE = 174;

/** @param {number} share */
const ease = (share) => (1 - Math.cos(Math.PI * share)) / 2;

/** @param {number} seconds @param {(share: number) => void} [act] @returns {Act} */
function* during(seconds, act) {
  let elapsed = 0;
  while (elapsed < seconds) {
    act?.(elapsed / seconds);
    elapsed += yield;
  }
  act?.(1);
}

/** Lets the finger come down, does something, and takes it away. @param {Screen} screen @param {() => Point} where @param {() => void} act @returns {Act} */
function* tap(screen, where, act) {
  const { finger } = screen;
  yield* during(0.35, (share) => {
    finger.point = where();
    finger.presence = share;
  });
  yield* during(0.12, (share) => {
    finger.press = share;
  });
  act();
  yield* during(0.3, (share) => {
    finger.press = 1 - share;
    finger.presence = 1 - share;
  });
}

/**
 * Lets the finger draw from one point to another.
 * @param {Screen} screen @param {{ from: () => Point, to: () => Point, seconds: number, act: (share: number) => void, end?: () => void }} way
 * @returns {Act}
 */
function* pull(screen, { from, to, seconds, act, end }) {
  const { finger } = screen;
  yield* during(0.35, (share) => {
    finger.point = from();
    finger.presence = share;
  });
  yield* during(0.12, (share) => {
    finger.press = share;
  });
  const first = from();
  const last = to();
  yield* during(seconds, (share) => {
    const way = ease(share);
    finger.point = { x: mix(first.x, last.x, way), y: mix(first.y, last.y, way) };
    act(way);
  });
  yield* during(0.2);
  end?.();
  yield* during(0.3, (share) => {
    finger.press = 1 - share;
    finger.presence = 1 - share;
  });
}

/** Opens the panel behind the camera, or closes it; upright, both are always there. @param {Screen} screen @param {boolean} isOpen @returns {Act} */
function* turnPanel(screen, isOpen) {
  if (!screen.isWide) return;
  const inner = { x: 40, y: 220 };
  const outer = { x: 205, y: 220 };
  yield* pull(screen, {
    from: () => (isOpen ? inner : outer),
    to: () => (isOpen ? outer : inner),
    seconds: 0.28,
    act: (share) => {
      if (share > 0.35) screen.isOpen = isOpen;
    },
  });
}

/** @param {Screen} screen */
const calm = (screen) => {
  screen.finger.presence = 0;
  screen.finger.press = 0;
  screen.marking = null;
  screen.held = null;
  screen.isOpen = false;
  const { practice } = screen;
  practice.speed = 1;
  practice.isMuted = { song: false, drums: false, click: false };
};

/** @param {Screen} screen */
const middle = (screen) => () => screen.middle;

/** @type {Step[]} */
export const STEPS = [
  {
    still: 6.2,
    begin(screen) {
      calm(screen);
      screen.practice.loop = null;
      screen.practice.place = 128;
      screen.practice.isPlaying = false;
    },
    *run(screen) {
      const { practice } = screen;
      yield* during(0.7);
      yield* tap(screen, middle(screen), () => {
        practice.isPlaying = true;
      });
      while (practice.place < FILL.to + 2) yield;
      yield* tap(screen, middle(screen), () => {
        practice.isPlaying = false;
      });
    },
  },
  {
    still: 7.2,
    begin(screen) {
      calm(screen);
      screen.practice.loop = null;
      screen.practice.place = FILL.to + 7;
      screen.practice.isPlaying = false;
    },
    *run(screen) {
      const { practice } = screen;
      yield* during(0.3);
      const place = practice.place;
      const way = (place - BEFORE) * screen.scale;
      const { x, y } = screen.middle;
      yield* pull(screen, {
        from: () => ({ x: x - way / 2, y: y + 20 }),
        to: () => ({ x: x + way / 2, y: y + 20 }),
        seconds: 0.7,
        act: (share) => {
          practice.place = mix(place, BEFORE, share);
        },
      });
      const above = screen.stage.y + 18;
      yield* pull(screen, {
        from: () => ({ x: screen.x(FILL.to) - 5, y: above }),
        to: () => ({ x: screen.x(FILL.from) + 5, y: above }),
        seconds: 1.1,
        act: () => {
          const bar = practice.bar(screen.place(screen.finger.point.x))[0];
          screen.marking = { from: Math.max(bar, FILL.from), to: FILL.to };
        },
        end: () => {
          screen.marking = null;
          practice.repeat({ ...FILL, kind: 'bars' });
        },
      });
      yield* during(0.3);
      yield* tap(screen, middle(screen), () => {
        practice.isPlaying = true;
      });
      yield* during(6.2);
    },
  },
  {
    still: 3.5,
    begin(screen) {
      calm(screen);
      screen.practice.repeat({ ...FILL, kind: 'bars' });
      screen.practice.isPlaying = true;
    },
    *run(screen) {
      const { practice } = screen;
      yield* during(0.4);
      yield* turnPanel(screen, true);
      yield* during(0.2);
      const { x, y, width, height } = screen.tempoBar;
      const first = practice.tempo;
      const start = { x: x + width * 0.72, y: y + (screen.isWide ? height / 2 : 18) };
      yield* pull(screen, {
        from: () => start,
        to: () => ({ x: start.x - (width * (first - SLOW)) / (first * 0.9), y: start.y }),
        seconds: 1.3,
        act: (share) => {
          screen.held = 'tempo';
          practice.tempo = Math.round(mix(first, SLOW, share) / 2) * 2;
        },
        end: () => {
          practice.tempo = SLOW;
          screen.held = null;
        },
      });
      yield* during(0.4);
      yield* turnPanel(screen, false);
      yield* during(6.4);
    },
  },
  {
    still: 2.9,
    begin(screen) {
      calm(screen);
      screen.practice.repeat({ ...FILL, kind: 'bars' });
      screen.practice.tempo = SLOW;
      screen.practice.isPlaying = true;
    },
    *run(screen) {
      const { practice } = screen;
      yield* during(0.4);
      yield* turnPanel(screen, true);
      yield* during(0.2);
      yield* tap(screen, () => {
        const { x, y, width, height } = screen.level('song');
        return { x: x + width / 2, y: y + height / 2 };
      }, () => {
        practice.isMuted.song = true;
      });
      yield* during(0.6);
      yield* turnPanel(screen, false);
      yield* during(6.4);
    },
  },
  {
    still: 3.4,
    begin(screen) {
      calm(screen);
      screen.practice.repeat({ ...FILL, kind: 'bars' });
      screen.practice.isPlaying = true;
    },
    *run(screen) {
      const { practice } = screen;
      yield* during(1.2);
      yield* tap(screen, () => screen.songPoint(118), () => {
        practice.touchSection(118);
      });
      while (practice.place < VERSE.to - 4) yield;
      yield* tap(screen, () => screen.songPoint(118), () => {
        practice.loop = null;
      });
      yield* during(4);
    },
  },
];

/** Runs the steps one after the other. */
export class Show {
  /** @type {Act | null} */ #act = null;
  index = 0;

  /** @param {Screen} screen @param {(index: number) => void} tell is called with each step that begins */
  constructor(screen, tell) {
    this.screen = screen;
    this.tell = tell;
  }

  /** @param {number} index */
  go(index) {
    const step = STEPS[index];
    if (!step) return;
    this.index = index;
    step.begin(this.screen);
    this.#act = step.run(this.screen);
    this.tell(index);
  }

  /** Lets time go by. @param {number} seconds */
  pass(seconds) {
    if (this.#act?.next(seconds).done) this.go((this.index + 1) % STEPS.length);
  }

  /** Ends the show and leaves everything as it is. */
  stop() {
    this.#act = null;
    this.screen.finger.presence = 0;
    this.screen.finger.press = 0;
    this.screen.held = null;
    this.screen.marking = null;
  }
}
