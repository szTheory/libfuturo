// SPDX-License-Identifier: Apache-2.0
// Local Neo Geo Pocket Color support. Every byte here is generated: no BIOS,
// cartridge or module is needed, and electron/ngpc.cjs imports no Electron.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import fsp from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import vm from "node:vm";
import { createRequire } from "node:module";
import { keyboardBits, SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";

const require = createRequire(import.meta.url);
const { BIOS_BYTES, CART_MAX_BYTES, packageNgpc } = require("../../electron/ngpc.cjs");
const { PLAYABLE_SYSTEMS } = require("../../electron/home.cjs");
const { createRecents, systemFor } = require("../../electron/recents.cjs");
const { createMetadata } = require("../../electron/metadata.cjs");

async function tempDir(t) {
  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), "libfuturo-ngpc-"));
  t.after(() => fsp.rm(dir, { recursive: true, force: true }));
  return dir;
}

function pattern(length, seed) {
  return Buffer.from(Uint8Array.from({ length }, (_, index) => (index * 31 + seed) & 0xff));
}

async function biosFile(dir, length = BIOS_BYTES) {
  const file = path.join(dir, "color-" + length + ".bin");
  await fsp.writeFile(file, pattern(length, 3));
  return file;
}

test("the package is the GSPK header, then the BIOS, then the cartridge", async t => {
  const dir = await tempDir(t);
  const bios = await biosFile(dir);
  const cart = pattern(4096, 11);
  const result = await packageNgpc(cart, bios);
  assert.equal(result.ok, true);
  const { bytes } = result;
  assert.equal(bytes.length, 16 + 65536 + cart.length);
  assert.equal(bytes.subarray(0, 4).toString("latin1"), "GSPK");
  assert.equal(bytes.readUInt32LE(4), 1);
  assert.equal(bytes.readUInt32LE(8), 65536);
  assert.equal(bytes.readUInt32LE(12), cart.length);
  assert.ok(bytes.subarray(16, 16 + 65536).equals(fs.readFileSync(bios)));
  assert.ok(bytes.subarray(16 + 65536).equals(cart));
});

test("the largest cartridge makes the largest package", async t => {
  const bios = await biosFile(await tempDir(t));
  const result = await packageNgpc(new Uint8Array(CART_MAX_BYTES), bios);
  assert.equal(CART_MAX_BYTES, 4194304);
  assert.equal(result.bytes.length, SYSTEMS.ngpc.maxBytes);
});

test("an unset or missing BIOS is no-bios, and no result names a path", async t => {
  const dir = await tempDir(t);
  for (const biosPath of [undefined, null, "", path.join(dir, "absent.bin")]) {
    const result = await packageNgpc(pattern(16, 1), biosPath);
    assert.deepEqual(result, { ok: false, reason: "no-bios" });
    assert.equal(JSON.stringify(result).includes(dir), false);
  }
});

test("only a regular 65536-byte file is a BIOS", async t => {
  const dir = await tempDir(t);
  for (const biosPath of [await biosFile(dir, 65535), await biosFile(dir, 65537), dir]) {
    const result = await packageNgpc(pattern(16, 1), biosPath);
    assert.deepEqual(result, { ok: false, reason: "bad-bios" });
    assert.equal(JSON.stringify(result).includes(dir), false);
  }
});

test("an empty, oversized or missing cartridge is bad-cart", async t => {
  const dir = await tempDir(t);
  const bios = await biosFile(dir);
  for (const cart of [new Uint8Array(0), new Uint8Array(CART_MAX_BYTES + 1), undefined, "rom"]) {
    const result = await packageNgpc(cart, bios);
    assert.deepEqual(result, { ok: false, reason: "bad-cart" });
    assert.equal(JSON.stringify(result).includes(dir), false);
  }
});

test(".ngc and .ngp are ngpc on the home list and in recents", async t => {
  const dir = await tempDir(t);
  for (const name of ["game.ngc", "GAME.NGP"]) {
    assert.equal(systemFor(name), "ngpc", name);
    assert.equal(PLAYABLE_SYSTEMS[path.extname(name).toLowerCase()], "ngpc", name);
  }
  const file = path.join(dir, "recents.json");
  createRecents({ file }).record({ path: path.join(dir, "game.ngc"), name: "game.ngc", size: 1 });
  assert.deepEqual(createRecents({ file }).list().map(entry => entry.system), ["ngpc"]);
});

test("the preload keeps ngpc recents", () => {
  const source = fs.readFileSync(new URL("../../electron/preload.cjs", import.meta.url), "utf8");
  const block = source.slice(source.indexOf("const RECENTS_SYSTEMS ="),
    source.indexOf("function dispatchRecents"));
  const context = {};
  vm.createContext(context);
  vm.runInContext(block + "\n;globalThis.__sanitize = sanitizeRecents;", context);
  const kept = context.__sanitize([{ id: "a", name: "Alpha", system: "ngpc" }]);
  assert.deepEqual(JSON.parse(JSON.stringify(kept)), [{ id: "a", name: "Alpha", system: "ngpc" }]);
});

test("metadata never looks up an ngpc game", async t => {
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
  const entry = { id: "a", name: "Alpha", system: "ngpc", contentSha256: "a".repeat(64) };
  const sent = [];
  await enrich([entry], item => sent.push(item));
  assert.deepEqual(await enrich.artwork(entry, true), {});
  await enrich.backfill([entry]);
  assert.deepEqual(requests, []);
  assert.deepEqual(sent, []);
});

test("the ngpc input bits match the module contract", () => {
  assert.deepEqual(SYSTEMS.ngpc.bits,
    { up: 1, down: 2, left: 4, right: 8, a: 16, b: 32, start: 64 });
  assert.equal(keyboardBits(["KeyZ", "ArrowRight"], "ngpc"), 16 | 8);
  assert.equal(keyboardBits(["Space", "KeyX", "Enter"], "ngpc"), 16 | 32 | 64);
});
