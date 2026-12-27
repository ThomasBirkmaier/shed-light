/** The addresses in the pages of the site, also those that only other sites follow. */

import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { HOME } from './server.js';
import { suite } from './suite.js';

/** The folder that visitors get. */
const SITE = new URL('../site/', import.meta.url);

/** Every link in a page and every file that it loads. */
const ADDRESS = /(?:href|src|srcset)="(?<address>[^"]*)"/gv;

/** What a page tells other sites, such as the picture that they show with a link. */
const TOLD = /content="(?<address>https:[^"]*)"/gv;

/**
 * Finds the addresses of the site itself in one of its pages.
 *
 * @param {string} page the file of the page
 * @returns {URL[]} the addresses, as they are online
 */
function ownAddresses(page) {
  const text = readFileSync(new URL(page, SITE), 'utf8');
  return [...text.matchAll(ADDRESS), ...text.matchAll(TOLD)]
    .map(({ groups }) => new URL(groups?.['address'] ?? '', HOME))
    .filter(({ href }) => href.startsWith(HOME));
}

/**
 * Checks that whatever a page names is there.
 *
 * @param {string} page the file of the page
 */
function checkAddresses(page) {
  const addresses = ownAddresses(page);
  assert.ok(addresses.length > 5, 'the test finds the addresses');
  for (const { href, hash, pathname } of addresses) {
    const name = pathname.slice(new URL(HOME).pathname.length) || 'index.html';
    const file = new URL(name, SITE);
    assert.ok(existsSync(file), `${page} names ${href}`);
    if (hash !== '') {
      assert.ok(readFileSync(file, 'utf8').includes(`id="${hash.slice(1)}"`), `${page}: ${hash}`);
    }
  }
}

suite({
  'the product page names only what is there'() {
    checkAddresses('index.html');
  },
  'the page about privacy names only what is there'() {
    checkAddresses('privacy.html');
  },
  'the page for support names only what is there'() {
    checkAddresses('support.html');
  },
});
