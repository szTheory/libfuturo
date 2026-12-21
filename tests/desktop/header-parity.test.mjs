// SPDX-License-Identifier: Apache-2.0
// Behavioral parity: the desktop header table must equal the browser host's
// table. Start the real createPlayerServer from examples/browser-player and
// compare its response headers to electron/security.cjs. serve.mjs is imported,
// never edited.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";
import { createPlayerServer } from "../../examples/browser-player/serve.mjs";

const require = createRequire(import.meta.url);
const { CSP, SECURITY_HEADERS, SHIPPED_META_CSP } = require("../../electron/security.cjs");

const REPO_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const PLAYER_ROOT = path.join(REPO_ROOT, "examples/browser-player");

test("the desktop header table equals the browser host's response headers", async t => {
  const server = await createPlayerServer({ root: PLAYER_ROOT });
  t.after(() => new Promise(resolve => server.close(resolve)));
  const { port } = server.address();
  const response = await fetch(`http://127.0.0.1:${port}/index.html`);
  assert.equal(response.status, 200);
  for (const [name, value] of Object.entries(SECURITY_HEADERS)) {
    assert.equal(
      response.headers.get(name.toLowerCase()),
      value,
      `${name} must equal the browser host's value`,
    );
  }
  assert.equal(response.headers.get("content-security-policy"), CSP);
});

test("the shipped meta string is the exact prefix of the desktop CSP", () => {
  assert.ok(CSP.startsWith(`${SHIPPED_META_CSP}; `), "the meta string must be an exact prefix");
  assert.ok(CSP.endsWith("; frame-ancestors 'none'"));
  assert.equal(CSP, `${SHIPPED_META_CSP}; frame-ancestors 'none'`);

  const html = fs.readFileSync(path.join(PLAYER_ROOT, "index.html"), "utf8");
  const match = html.match(/<meta http-equiv="Content-Security-Policy" content="([^"]+)">/);
  assert.ok(match, "the shipped page must carry a meta CSP");
  assert.equal(match[1], SHIPPED_META_CSP);
});
