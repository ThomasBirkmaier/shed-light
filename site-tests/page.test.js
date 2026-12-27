/**
 * The page in a browser, as visitors with different windows and wishes see it. `CHROME` names the
 * browser; without it, the installed Google Chrome opens the page.
 */

import assert from 'node:assert/strict';
import { chromium } from 'playwright-core';
import { serve } from './server.js';
import { suite } from './suite.js';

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
  const browser = await chromium.launch(
    executablePath === undefined ? { channel: 'chrome' } : { executablePath },
  );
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
 * @param {Page} page the page
 * @returns {Promise<string>} the picture
 */
async function takePicture(page) {
  return page
    .locator('#screen')
    .evaluate((canvas) => (canvas instanceof HTMLCanvasElement ? canvas.toDataURL() : ''));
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

  'A touch of the phone takes over': async () =>
    visit({ viewport: MAC }, '', async (page) => {
      await page.locator('#screen').click();
      await page.waitForTimeout(200);
      const first = await takePicture(page);
      await page.waitForTimeout(300);
      assert.notEqual(await takePicture(page), first);
      assert.ok(await page.locator(STEPS).first().isChecked());
    }),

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

  'Every picture loads, light and dark': async () => {
    await Promise.all(
      /** @type {const} */ (['light', 'dark']).flatMap((colorScheme) =>
        [MAC, ...PHONES].map(async (viewport) =>
          visit({ viewport, colorScheme }, '', async (page) => {
            // Each of them waits until somebody scrolls there; `decode` fails without a picture.
            const count = await page.evaluate(async () => {
              const pictures = [...document.images];
              await Promise.all(
                pictures.map(async (picture) => {
                  picture.loading = 'eager';
                  await picture.decode();
                }),
              );
              return pictures.length;
            });
            assert.equal(count, 8);
          }),
        ),
      ),
    );
  },
});
