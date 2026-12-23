// SPDX-License-Identifier: Apache-2.0
// The preload's recents surface. A sandboxed preload may require only
// "electron", so its sanitizer is evaluated from source here and pinned: the
// page receives names and ids only, never a path, and an open sends an id only.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const here = path.dirname(fileURLToPath(import.meta.url));
const source = fs.readFileSync(path.join(here, "../../electron/preload.cjs"), "utf8");

function recentsPolicy() {
  const start = source.indexOf("const RECENTS_SYSTEMS =");
  const end = source.indexOf("function dispatchRecents");
  assert.ok(start >= 0 && end > start, "the preload recents block is present");
  const block = source.slice(start, end);
  const context = {};
  vm.createContext(context);
  vm.runInContext(
    `${block}\n;globalThis.__recents = { sanitizeRecents, recentId, RECENTS_MAX };`,
    context,
  );
  return context.__recents;
}

test("the preload recents sanitizer drops paths and invalid entries", () => {
  const { sanitizeRecents } = recentsPolicy();
  const list = [
    { id: "a", name: "Alpha", system: "nes", path: "/secret/alpha.nes" },
    { id: "b", name: "Beta", system: "a78", path: "/secret/beta.a78" },
    { id: "c", name: "Bad", system: "snes" },
    { id: "", name: "Empty id", system: "nes" },
    { id: "d", name: "", system: "nes" },
    null,
    "not an entry",
  ];
  const safe = sanitizeRecents(list);
  // The VM context gives the result its own prototypes; compare plain JSON.
  assert.deepEqual(JSON.parse(JSON.stringify(safe)), [
    { id: "a", name: "Alpha", system: "nes" },
    { id: "b", name: "Beta", system: "a78" },
  ]);
  assert.equal(JSON.stringify(safe).includes("path"), false);
  assert.equal(JSON.stringify(safe).includes("/secret"), false);
  assert.equal(sanitizeRecents("nope").length, 0);
});

test("the preload recents sanitizer caps the list at five", () => {
  const { sanitizeRecents, RECENTS_MAX } = recentsPolicy();
  const list = Array.from({ length: 8 }, (_, index) => ({
    id: `id-${index}`, name: `Game ${index}`, system: "nes", path: `/secret/${index}.nes`,
  }));
  assert.equal(RECENTS_MAX, 5);
  assert.equal(sanitizeRecents(list).length, 5);
});

test("the preload accepts only a bounded string id", () => {
  const { recentId } = recentsPolicy();
  assert.equal(recentId({ id: "abc" }), "abc");
  assert.equal(recentId({ id: "" }), null);
  assert.equal(recentId({ id: 42 }), null);
  assert.equal(recentId({ id: "x".repeat(65) }), null);
  assert.equal(recentId(null), null);
});

test("the preload forwards only ids and sanitized lists", () => {
  assert.match(source, /window\.addEventListener\("lf:recents-request"/);
  assert.match(source, /window\.addEventListener\("lf:open-recent"/);
  assert.match(source, /ipcRenderer\.send\(OPEN_RECENT_CHANNEL, \{ id \}\)/);
  assert.match(source, /dispatchRecents\(list\)/);
  assert.match(source, /sanitizeRecents\(list\)/);
});
