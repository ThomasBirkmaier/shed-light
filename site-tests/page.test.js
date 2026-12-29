/**
 * The page in a browser, as visitors with different windows and wishes see it. `CHROME` names the
 * browser; without it, the one that belongs to the locked version of Playwright opens the page.
 */

import { chromium } from 'playwright-core';
import { serve } from './server.js';
import { assert, suite } from './suite.js';

/** @typedef {import('playwright-core').BrowserContextOptions} Visitor */
/** @typedef {import('playwright-core').Page} Page */

/** A window on a Mac. */
const MAC = { width: 1440, height: 790 };

/** An iPhone, and the narrowest one. */
const PHONES = [
  { width: 440, height: 860 },
  { width: 375, height: 620 },
];

/** The steps of the show, as a visitor chooses them. */
const STEPS = 'input[name="step"]';

/**
 * Opens a page of the site and closes the browser afterwards. A page that logs anything, for example
 * because its rules refuse a file, fails the test.
 *
 * @param {Visitor} visitor the window and the wishes of the visitor
 * @param {string} path the page
 * @param {(page: Page) => Promise<void>} look checks the page
 */
async function visit(visitor, path, look) {
  const server = await serve();
  const executablePath = process.env['CHROME'];
  const browser = await chromium.launch(executablePath === undefined ? {} : { executablePath });
  try {
    const context = await browser.newContext(visitor);
    const page = await context.newPage();
    /** @type {string[]} */
    const problems = [];
    page.on('console', (message) => problems.push(message.text()));
    page.on('pageerror', (error) => problems.push(error.message));
    page.on('requestfailed', (request) => problems.push(request.url()));
    page.on('request', (request) => {
      if (!request.url().startsWith(server.address)) {
        problems.push(`The page asks ${request.url()}`);
      }
    });
    await page.goto(`${server.address}${path}`, { waitUntil: 'networkidle' });
    await look(page);
    assert.deepEqual(problems, []);
  } finally {
    await browser.close();
    server.close();
  }
}

/**
 * Takes what the phone shows.
 *
 * @param {Page} page what the visitor sees
 * @returns {Promise<string>} its canvas as an address with all of its data
 */
async function takePicture(page) {
  return page
    .locator('#screen')
    .evaluate((canvas) => (canvas instanceof HTMLCanvasElement ? canvas.toDataURL() : ''));
}

/**
 * Loads every picture of the page. Each of them waits until somebody scrolls there.
 *
 * @param {Page} page what the visitor sees
 * @returns {Promise<{ address: string, text: string }[]>} the files that the browser chose
 */
async function loadPictures(page) {
  return page.evaluate(async () =>
    Promise.all(
      [...document.images].map(async (picture) => {
        picture.loading = 'eager';
        // This fails without a picture.
        await picture.decode();
        const address = picture.currentSrc;
        return { address, text: await (await fetch(address)).text() };
      }),
    ),
  );
}

/**
 * Whether the phone moves. What still fades from the touch before may go on for a moment.
 *
 * @param {Page} page what the visitor sees
 * @returns {Promise<boolean>} true if its picture changes
 */
async function moves(page) {
  await page.waitForTimeout(500);
  const picture = await takePicture(page);
  await page.waitForTimeout(700);
  return (await takePicture(page)) !== picture;
}

/**
 * Counts the dark points where the tempo stands: beside the camera of an iPhone on its side, below
 * the notes of an upright one.
 *
 * @param {Visitor} visitor the window and the wishes of the visitor
 * @returns {Promise<number>} the share of the points that are dark
 */
async function countInk(visitor) {
  const part = visitor.viewport === MAC ? [0.01, 0.15, 0.05, 0.1] : [0.03, 0.75, 0.3, 0.06];
  let share = 0;
  await visit({ ...visitor, reducedMotion: 'reduce' }, '', async (page) => {
    share = await page.locator('#screen').evaluate((canvas, [x = 0, y = 0, wide = 0, high = 0]) => {
      if (!(canvas instanceof HTMLCanvasElement)) {
        return 0;
      }
      const { width, height } = canvas;
      const box = /** @type {const} */ ([x * width, y * height, wide * width, high * height]);
      const { data } = canvas.getContext('2d')?.getImageData(...box) ?? { data: [] };
      let dark = 0;
      // Each point has four numbers: its red, green, blue and opacity.
      for (let index = 0; index < data.length; index += 4) {
        dark += Number(data[index]) < 128 ? 4 : 0;
      }
      return dark / data.length;
    }, part);
  });
  return share;
}

suite({
  'The app plays by itself and stops when the visitor wants it': async () =>
    visit({ viewport: MAC }, '', async (page) => {
      const first = await takePicture(page);
      await page.waitForTimeout(1500);
      assert.notEqual(await takePicture(page), first);
      await page.getByRole('button', { name: 'Pause' }).click();
      const second = await takePicture(page);
      await page.waitForTimeout(300);
      assert.equal(await takePicture(page), second);
      await page.getByRole('button', { name: 'Play' }).click();
      await page.waitForTimeout(1500);
      assert.notEqual(await takePicture(page), second);
    }),

  'A touch of the phone takes over, and a step begins again': async () =>
    visit({ viewport: MAC }, '', async (page) => {
      const mark = page.getByRole('radio', { name: 'Mark the fill' });
      await mark.check();
      await page.locator('#screen').click();
      assert.ok(await moves(page), 'the first tap plays');
      await page.locator('#screen').click();
      assert.ok(!(await moves(page)), 'the second tap stops, and the show stays away');
      await mark.click();
      assert.ok(await moves(page), 'the step that was chosen already');
    }),

  'A touch also plays where the visitor wants no motion': async () =>
    visit({ viewport: MAC, reducedMotion: 'reduce' }, '', async (page) => {
      await page.locator('#screen').click();
      assert.ok(await moves(page));
      assert.ok(await page.getByRole('button', { name: 'Pause' }).isVisible());
    }),

  'A phone that turns keeps what the visitor did': async () =>
    visit({ viewport: MAC }, '', async (page) => {
      const canvas = page.locator('#screen');
      await canvas.click();
      assert.ok(await moves(page), 'the first tap plays');
      await canvas.click();
      await page.waitForTimeout(500);
      const before = await takePicture(page);
      await page.setViewportSize({ width: 440, height: 860 });
      const box = await canvas.boundingBox();
      assert.ok(box !== null && box.height > box.width);
      assert.ok(!(await moves(page)), 'the show does not begin again');
      const isDrawnUpright = await canvas.evaluate(
        (element) => element instanceof HTMLCanvasElement && element.height > element.width,
      );
      assert.ok(isDrawnUpright, 'the app is drawn upright as well');
      await page.setViewportSize(MAC);
      await page.waitForTimeout(500);
      assert.equal(await takePicture(page), before);
    }),

  'The phone shows its tempo and follows the colors of the visitor': async () => {
    await Promise.all(
      [MAC, ...PHONES].map(async (viewport) => {
        const light = await countInk({ viewport, colorScheme: 'light' });
        const dark = await countInk({ viewport, colorScheme: 'dark' });
        assert.ok(light > 0.02 && light < 0.5, `${light} of the light picture is dark`);
        assert.ok(dark > 0.5 && dark < 0.98, `${dark} of the dark picture is dark`);
      }),
    );
  },

  'The arrow keys go from step to step': async () =>
    visit({ viewport: MAC }, '', async (page) => {
      await page.locator(STEPS).first().focus();
      await page.keyboard.press('ArrowRight');
      assert.ok(await page.locator(STEPS).nth(1).isChecked());
    }),

  'Without motion, each step is a picture that stands still': async () =>
    visit({ viewport: MAC, reducedMotion: 'reduce' }, '', async (page) => {
      const first = await takePicture(page);
      await page.waitForTimeout(300);
      assert.equal(await takePicture(page), first);
      await page.getByRole('radio', { name: 'Slow it down' }).check();
      assert.notEqual(await takePicture(page), first);
      assert.ok(await page.getByRole('button', { name: 'Play' }).isVisible());
    }),

  'Without a script, a picture shows the app': async () =>
    visit({ viewport: MAC, javaScriptEnabled: false }, '', async (page) => {
      assert.ok(await page.locator('#picture').isVisible());
      assert.ok(await page.locator('#screen').isHidden());
      assert.ok(await page.locator('#hint').isHidden());
    }),

  'The iPhone stands upright where the window is narrow': async () => {
    await Promise.all(
      PHONES.map(async (viewport) =>
        visit({ viewport, isMobile: true, hasTouch: true }, '', async (page) => {
          const box = await page.locator('#screen').boundingBox();
          assert.ok(box !== null && box.height > box.width);
        }),
      ),
    );
  },

  'No page is wider than its window': async () => {
    await Promise.all(
      [MAC, { width: 834, height: 1112 }, ...PHONES].flatMap((viewport) =>
        ['', 'privacy.html', 'support.html'].map(async (path) =>
          visit({ viewport }, path, async (page) => {
            const width = await page.evaluate(() => document.documentElement.scrollWidth);
            assert.equal(width, viewport.width);
          }),
        ),
      ),
    );
  },

  'Every page shows the way to the repository at once': async () => {
    await Promise.all(
      [MAC, ...PHONES].flatMap((viewport) =>
        ['', 'privacy.html', 'support.html'].map(async (path) =>
          visit({ viewport }, path, async (page) => {
            const link = page.locator('header').getByRole('link', { exact: true, name: 'GitHub' });
            const box = await link.boundingBox();
            assert.ok(box !== null && box.y + box.height < 80, `${path} at ${viewport.width}`);
            const address = await link.getAttribute('href');
            assert.equal(address, 'https://github.com/ThomasBirkmaier/shed-light');
          }),
        ),
      ),
    );
  },

  'Every picture loads, in a file for light or for dark': async () => {
    await Promise.all(
      /** @type {const} */ (['light', 'dark']).flatMap((colorScheme) =>
        [MAC, ...PHONES].map(async (viewport) =>
          visit({ viewport, colorScheme }, '', async (page) => {
            const pictures = await loadPictures(page);
            const files = pictures.filter(({ address }) => !address.endsWith('/icon.svg'));
            assert.deepEqual([pictures.length, files.length], [8, 7]);
            for (const { address, text } of files) {
              assert.ok(address.includes(`-${colorScheme}.`), `${address} is not ${colorScheme}`);
              // Safari can draw such a file in the wrong scheme and leaves it like that.
              assert.ok(!text.includes('prefers-color-scheme'), `${address} chooses by itself`);
            }
          }),
        ),
      ),
    );
  },
});
