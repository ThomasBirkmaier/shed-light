/**
 * Shows how a fill is practiced: one step after the other, each with the touches that a drummer makes.
 * A step begins from a state of its own, so that a visitor can go to any of them.
 */

import { mix } from './numbers.js';

/** @typedef {import('./screen.js').Point} Point */
/** @typedef {import('./screen.js').Screen} Screen */
/** @typedef {Generator<undefined, void, number>} Act Goes on with each call, which gives the seconds that went by. */

/**
 * One step of the show.
 *
 * @typedef {object} Step
 * @property {number} still the second that says most about the step
 * @property {(screen: Screen) => void} begin puts the screen into the state from which the step begins
 * @property {(screen: Screen) => Act} run does the step
 */

/**
 * The way of a finger.
 *
 * @typedef {object} Way
 * @property {() => Point} from where it comes down
 * @property {() => Point} to where it leaves
 * @property {number} seconds how long it is on its way
 * @property {(share: number) => void} act is called on the way, with how much of it is done
 * @property {() => void} [end] is called before the finger leaves
 */

/** The fill, with the bar before it. */
const FILL = { from: 160, to: 192 };

/** A place in the middle of the verse, which ends with the fill. */
const VERSE = 118;

/** How far below the upper edge of the notes a finger marks bars, in points. */
const ABOVE = 18;

/** The tempo at which the fill is practiced. */
const SLOW = 80;

/** From this place, both bars are in sight. */
const BEFORE = 174;

/** How long a finger takes to appear, to press and to leave, in seconds. */
const TOUCH = { appear: 0.35, press: 0.12, leave: 0.3 };

/**
 * Lets a way begin and end gently.
 *
 * @param {number} share how much of the time is over, from 0 to 1
 * @returns {number} how much of the way is done
 */
function ease(share) {
  return (1 - Math.cos(Math.PI * share)) / 2;
}

/**
 * Lets time go by.
 *
 * @param {number} seconds how much
 * @param {(share: number) => void} [act] is called on the way, with how much of the time is over
 * @returns {Act} the rest of the time
 * @yields {undefined} after each picture
 */
function* during(seconds, act) {
  let elapsed = 0;
  while (elapsed < seconds) {
    act?.(elapsed / seconds);
    elapsed += yield;
  }
  act?.(1);
}

/**
 * Lets the finger come down.
 *
 * @param {Screen} screen what is on the screen
 * @param {() => Point} where the place
 * @returns {Act} the rest of it
 * @yields {undefined} after each picture
 */
function* press({ finger }, where) {
  yield* during(TOUCH.appear, (share) => {
    finger.point = where();
    finger.presence = share;
  });
  yield* during(TOUCH.press, (share) => {
    finger.press = share;
  });
}

/**
 * Takes the finger away.
 *
 * @param {Screen} screen what is on the screen
 * @returns {Act} the rest of it
 * @yields {undefined} after each picture
 */
function* leave({ finger }) {
  yield* during(TOUCH.leave, (share) => {
    finger.press = 1 - share;
    finger.presence = 1 - share;
  });
}

/**
 * Lets the finger tap.
 *
 * @param {Screen} screen what is on the screen
 * @param {() => Point} where the place
 * @param {() => void} act does what the tap does
 * @returns {Act} the rest of it
 * @yields {undefined} after each picture
 */
function* tap(screen, where, act) {
  yield* press(screen, where);
  act();
  yield* leave(screen);
}

/**
 * Lets the finger draw from one point to another.
 *
 * @param {Screen} screen what is on the screen
 * @param {Way} way from where to where, and what happens on it
 * @returns {Act} the rest of it
 * @yields {undefined} after each picture
 */
function* pull(screen, { from, to, seconds, act, end }) {
  yield* press(screen, from);
  const first = from();
  const last = to();
  yield* during(seconds, (share) => {
    const way = ease(share);
    screen.finger.point = { x: mix(first.x, last.x, way), y: mix(first.y, last.y, way) };
    act(way);
  });
  yield* during(0.2);
  end?.();
  yield* leave(screen);
}

/**
 * Opens the panel behind the camera, or closes it. Upright, the controls are always there.
 *
 * @param {Screen} screen what is on the screen
 * @param {boolean} isOpen whether to open it
 * @returns {Act} the rest of it
 * @yields {undefined} after each picture
 */
function* turnPanel(screen, isOpen) {
  if (!screen.isWide) {
    return;
  }
  const inner = { x: 40, y: 220 };
  const outer = { x: 205, y: 220 };
  yield* pull(screen, {
    from: () => (isOpen ? inner : outer),
    to: () => (isOpen ? outer : inner),
    seconds: 0.28,
    act: (share) => {
      if (share > 0.35) {
        screen.isOpen = isOpen;
      }
    },
  });
}

/**
 * Plays the song or stops it, with a tap in the middle of the notes.
 *
 * @param {Screen} screen what is on the screen
 * @param {boolean} isPlaying whether the song plays afterwards
 * @returns {Act} what the finger does
 */
function tapNotes(screen, isPlaying) {
  return tap(
    screen,
    () => screen.middle,
    () => {
      screen.practice.isPlaying = isPlaying;
    },
  );
}

/**
 * Taps the verse below the notes, which then repeats or goes on.
 *
 * @param {Screen} screen what is on the screen
 * @returns {Act} what the finger does
 */
function tapVerse(screen) {
  return tap(
    screen,
    () => screen.songPoint(VERSE),
    () => {
      screen.practice.touchSection(VERSE);
    },
  );
}

/**
 * Takes the finger away and lets go of everything.
 *
 * @param {Screen} screen what is on the screen
 */
function release(screen) {
  screen.finger.presence = 0;
  screen.finger.press = 0;
  screen.marking = null;
  screen.held = null;
}

/**
 * Brings the app back to how it was, whatever a visitor or the step before changed.
 *
 * @param {Screen} screen what is on the screen
 */
function reset(screen) {
  release(screen);
  screen.isOpen = false;
  screen.reset();
}

/**
 * Begins at a place.
 *
 * @param {Screen} screen what is on the screen
 * @param {number} place a place in the song
 */
function beginAt(screen, place) {
  reset(screen);
  screen.practice.place = place;
}

/**
 * Begins with the fill, which plays and repeats.
 *
 * @param {Screen} screen what is on the screen
 */
function beginFill(screen) {
  reset(screen);
  screen.practice.mark(FILL);
  screen.practice.isPlaying = true;
}

/** @type {Step} */
const PLAY = {
  still: 6.2,
  begin(screen) {
    beginAt(screen, 128);
  },
  *run(screen) {
    yield* during(0.7);
    yield* tapNotes(screen, true);
    while (screen.practice.place < FILL.to + 2) {
      yield;
    }
    yield* tapNotes(screen, false);
  },
};

/** @type {Step} */
const MARK = {
  still: 7.2,
  begin(screen) {
    beginAt(screen, FILL.to + 7);
  },
  *run(screen) {
    const { practice, stage, middle } = screen;
    yield* during(0.3);
    const { place } = practice;
    const way = ((place - BEFORE) * screen.view.scale) / 2;
    const y = middle.y + 20;
    yield* pull(screen, {
      from: () => ({ x: middle.x - way, y }),
      to: () => ({ x: middle.x + way, y }),
      seconds: 0.7,
      act: (share) => {
        practice.place = mix(place, BEFORE, share);
      },
    });
    const above = stage.y + ABOVE;
    yield* pull(screen, {
      from: () => ({ x: screen.x(FILL.to) - 5, y: above }),
      to: () => ({ x: screen.x(FILL.from) + 5, y: above }),
      seconds: 1.1,
      act: () => {
        const [bar] = practice.bar(screen.place(screen.finger.point.x));
        screen.marking = { from: Math.max(bar, FILL.from), to: FILL.to };
      },
      end: () => {
        screen.marking = null;
        practice.mark(FILL);
      },
    });
    yield* during(0.3);
    yield* tapNotes(screen, true);
    yield* during(6.2);
  },
};

/** @type {Step} */
const SLOW_DOWN = {
  still: 3.5,
  begin: beginFill,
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
};

/** @type {Step} */
const MUTE = {
  still: 2.9,
  begin(screen) {
    beginFill(screen);
    screen.practice.tempo = SLOW;
  },
  *run(screen) {
    yield* during(0.4);
    yield* turnPanel(screen, true);
    yield* during(0.2);
    yield* tap(
      screen,
      () => {
        const { x, y, width, height } = screen.level('song');
        return { x: x + width / 2, y: y + height / 2 };
      },
      () => {
        screen.practice.isMuted.song = true;
      },
    );
    yield* during(0.6);
    yield* turnPanel(screen, false);
    yield* during(6.4);
  },
};

/** @type {Step} */
const RETURN = {
  still: 5.5,
  begin: beginFill,
  *run(screen) {
    const { practice } = screen;
    yield* during(0.6);
    // While the bars are on, the song would come back to them after the verse.
    yield* tap(
      screen,
      () => ({ x: screen.x((FILL.from + FILL.to) / 2), y: screen.stage.y + ABOVE }),
      () => {
        practice.touchBars(FILL.from);
      },
    );
    yield* during(0.4);
    yield* tapVerse(screen);
    // The verse goes on where the music is, so its first round is a short one.
    while (practice.place >= FILL.from) {
      yield;
    }
    while (practice.place < FILL.to - 4) {
      yield;
    }
    yield* tapVerse(screen);
    yield* during(4);
  },
};

/**
 * The steps, in the order of the page.
 *
 * @type {readonly Step[]}
 */
export const STEPS = [PLAY, MARK, SLOW_DOWN, MUTE, RETURN];

/** Runs the steps one after the other. */
export class Show {
  /** The step that runs. */
  index = 0;

  /** @type {Screen} */
  #screen;

  /** @type {(index: number) => void} */
  #tell;

  /** @type {Act | null} */
  #act = null;

  /**
   * Takes a screen; `go` begins the show.
   *
   * @param {Screen} screen where the show runs
   * @param {(index: number) => void} tell is called with each step that begins
   */
  constructor(screen, tell) {
    this.#screen = screen;
    this.#tell = tell;
  }

  /**
   * Whether the show goes on.
   *
   * @returns {boolean} false once a visitor took over
   */
  get isRunning() {
    return this.#act !== null;
  }

  /**
   * Begins a step.
   *
   * @param {number} index its place in the order of the page
   */
  go(index) {
    const step = STEPS[index];
    if (step === undefined) {
      return;
    }
    this.index = index;
    step.begin(this.#screen);
    this.#act = step.run(this.#screen);
    this.#tell(index);
  }

  /**
   * Lets time go by. The next step begins when one is over.
   *
   * @param {number} seconds how much
   */
  pass(seconds) {
    if (this.#act?.next(seconds).done === true) {
      this.go((this.index + 1) % STEPS.length);
    }
  }

  /** Ends the show and leaves the song as it is. */
  stop() {
    this.#act = null;
    release(this.#screen);
  }
}
