// SPDX-License-Identifier: Apache-2.0
// Local Neo Geo support in the desktop shell. No module or content is needed.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import fsp from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import vm from "node:vm";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const { PLAYABLE_SYSTEMS } = require("../../electron/home.cjs");
const { createRecents, systemFor } = require("../../electron/recents.cjs");
const { createMetadata } = require("../../electron/metadata.cjs");
const { isSupportedName } = require("../../electron/intake.cjs");

async function tempDir(t) {
  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), "libfuturo-neogeo-"));
  t.after(() => fsp.rm(dir, { recursive: true, force: true }));
  return dir;
}

test(".gnmv is neogeo at intake, on the home list and in recents", async t => {
  const dir = await tempDir(t);
  for (const name of ["game.gnmv", "GAME.GNMV"]) {
    assert.equal(isSupportedName(name), true, name);
    assert.equal(systemFor(name), "neogeo", name);
    assert.equal(PLAYABLE_SYSTEMS[path.extname(name).toLowerCase()], "neogeo", name);
  }
  const file = path.join(dir, "recents.json");
  createRecents({ file }).record({ path: path.join(dir, "game.gnmv"), name: "game.gnmv", size: 1 });
  assert.deepEqual(createRecents({ file }).list().map(entry => entry.system), ["neogeo"]);
});

test("the preload keeps neogeo recents", () => {
  const source = fs.readFileSync(new URL("../../electron/preload.cjs", import.meta.url), "utf8");
  const block = source.slice(source.indexOf("const RECENTS_SYSTEMS ="),
    source.indexOf("function dispatchRecents"));
  const context = {};
  vm.createContext(context);
  vm.runInContext(block + "\n;globalThis.__sanitize = sanitizeRecents;", context);
  const kept = context.__sanitize([{ id: "a", name: "Alpha", system: "neogeo" }]);
  assert.deepEqual(JSON.parse(JSON.stringify(kept)), [{ id: "a", name: "Alpha", system: "neogeo" }]);
});

test("metadata never looks up a neogeo game", async t => {
  const dir = await tempDir(t);
  const requests = [];
  const enrich = createMetadata({
    directory: path.join(dir, "metadata"),
    mediaDirectory: path.join(dir, "media"),
    language: "en",
    fetcher: async url => {
      requests.push(url);
      throw new Error("offline");
    },
  });
  const entry = { id: "a", name: "Alpha", system: "neogeo", contentSha256: "a".repeat(64) };
  const sent = [];
  await enrich([entry], item => sent.push(item));
  assert.deepEqual(await enrich.artwork(entry, true), {});
  await enrich.backfill([entry]);
  assert.deepEqual(requests, []);
  assert.deepEqual(sent, []);
});
