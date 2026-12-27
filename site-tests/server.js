/** Serves the page to the tests as GitHub Pages does: in a folder below the address. */

import { once } from 'node:events';
import { readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { extname } from 'node:path';

/** Where the site is online. */
export const HOME = 'https://thomasbirkmaier.github.io/shed-light/';

/** The folder below the address. */
const FOLDER = new URL(HOME).pathname;

/**
 * The kinds of files on the page.
 *
 * @type {Record<string, string>}
 */
const KINDS = {
  '.css': 'text/css',
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.webp': 'image/webp',
};

/**
 * Reads a file of the page.
 *
 * @param {string} path its path, below the address
 * @returns {Promise<{ status: number, kind: string, body: Buffer }>} what the server answers
 */
async function answer(path) {
  const name = path.endsWith('/') ? `${path}index.html` : path;
  const file = new URL(`../site/${name.replace(FOLDER, '')}`, import.meta.url);
  const kind = KINDS[extname(name)];
  try {
    if (kind !== undefined && name.startsWith(FOLDER)) {
      return { status: 200, kind, body: await readFile(file) };
    }
  } catch {
    // There is no such file, which is what the answer below says.
  }
  return { status: 404, kind: 'text/plain', body: Buffer.from('Not found') };
}

/**
 * Starts the server.
 *
 * @returns {Promise<{ address: string, close: () => void }>} where the page is, and what ends the server
 * @rejects {TypeError} if the system gives the server no port
 */
export async function serve() {
  const server = createServer((request, response) => {
    answer(new URL(request.url ?? '/', 'http://localhost').pathname)
      .then(({ status, kind, body }) => {
        response.writeHead(status, { 'content-type': kind }).end(body);
      })
      .catch((/** @type {unknown} */ error) => {
        response.writeHead(500).end(String(error));
      });
  });
  server.listen(0);
  await once(server, 'listening');
  const place = server.address();
  if (place === null || typeof place === 'string') {
    throw new TypeError('The server has no port');
  }
  return {
    address: `http://localhost:${place.port}${FOLDER}`,
    close: () => {
      server.close();
    },
  };
}
