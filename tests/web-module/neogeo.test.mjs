// SPDX-License-Identifier: Apache-2.0
// The local Neo Geo registration: the input layout and the identity gate in
// front of the core. Every byte here is generated; no module or provider
// content is needed, because a refused file never reaches the core.
import assert from "node:assert/strict";
import test from "node:test";

import { createPlayer, gamepadBits, keyboardBits, SYSTEMS }
  from "../../examples/browser-player/libfuturo-player.mjs";
import { installPage } from "./fake-dom.mjs";

const SIZE = 1057264;
const DIGEST = "1cc01df8332da743dbab7ee9bd9d1f6bd9ab812cdaa0ad11d3f11d281a1ca4d7";
const REFUSAL = "this local Neo Geo build plays only the unchanged Star Catch test game";
const assetBase = new URL("fake-glue/", import.meta.url).href;
const source = name => new URL("../../examples/browser-player/" + name, import.meta.url).href;
const hostFiles = {
  saveRules: source("saves.mjs"),
  pacing: source("pacing.mjs"),
  coreProtocol: source("core-protocol.mjs"),
  host: source("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
};
// A module that does not exist: a load that reaches the core fails at startup.
const files = { ...hostFiles, neogeo: { module: "absent.mjs", wasm: null } };
// The save rules with a hash that always answers the accepted digest, so each
// other requirement can be seen to refuse on its own.
const trustingSaves = "data:text/javascript," + encodeURIComponent(
  `export * from ${JSON.stringify(source("saves.mjs"))};\n`
  + `export const sha256Hex = async () => ${JSON.stringify(DIGEST)};`);

function bundle({ size = SIZE, version = 3, magic = "GNMV" } = {}) {
  const bytes = new Uint8Array(size);
  bytes.set([...magic].map(letter => letter.charCodeAt(0)));
  if (size >= 8) new DataView(bytes.buffer).setUint32(4, version);
  return bytes;
}

const named = bytes => ({
  name: "star.gnmv", size: bytes.length, arrayBuffer: async () => bytes.slice().buffer,
});

async function load(content, options = {}) {
  const page = installPage();
  const player = createPlayer(page.canvas, { assetBase, files, ...options });
  try {
    await player.load(content);
    return { ok: true };
  } catch (error) {
    return { code: error.code, detail: error.detail };
  } finally {
    await player.destroy();
  }
}

const refused = { code: "unsupported", detail: REFUSAL };
const reachedCore = { code: "failed", detail: "startup" };

test("the neogeo table matches the provider's input mask and limits", () => {
  const table = SYSTEMS.neogeo;
  assert.deepEqual(table.bits, {
    coin: 0x01, start: 0x02, up: 0x04, down: 0x08, left: 0x10, right: 0x20,
    a: 0x40, b: 0x80, c: 0x100, d: 0x200,
  });
  assert.deepEqual(table.profiles,
    { ntsc: { profile: "glueyneo-mvs-v1", play: "glueyneo-mvs-v1-rgb24" } });
  assert.equal(table.maxBytes, SIZE);
  assert.equal(table.mediaMaxBytes, undefined, "no battery save, so no media cap");
});

test("each neogeo key and pad button maps to its bit", () => {
  for (const [code, bit] of [
    ["Enter", 0x02], ["ArrowLeft", 0x10], ["ArrowRight", 0x20], ["KeyZ", 0x40], ["Space", 0x40],
    ["ArrowUp", 0x04], ["ArrowDown", 0x08], ["KeyX", 0x80], ["KeyC", 0x100], ["KeyV", 0x200],
    ["ShiftRight", 0x01],
  ]) {
    assert.equal(keyboardBits([code], "neogeo"), bit, code);
  }
  const pad = button => ({
    mapping: "standard", connected: true, axes: [0, 0],
    buttons: Array.from({ length: 17 }, (_, index) => ({ pressed: index === button })),
  });
  for (const [button, bit] of [
    [0, 0x40], [1, 0x80], [2, 0x100], [3, 0x200], [8, 0x01], [9, 0x02],
    [12, 0x04], [13, 0x08], [14, 0x10], [15, 0x20],
  ]) {
    assert.equal(gamepadBits([pad(button)], "neogeo"), bit, `button ${button}`);
  }
});

test("content that is not the accepted bundle is refused before the core", async () => {
  // A generated bundle of the right size and version has the wrong hash.
  assert.deepEqual(await load(bundle()), refused);
  assert.deepEqual(await load(named(bundle())), refused);
  for (const [name, content] of [
    ["truncated", bundle({ size: SIZE >> 1 })],
    ["one byte short", bundle({ size: SIZE - 1 })],
    ["trailing byte", bundle({ size: SIZE + 1 })],
    ["header only", bundle({ size: 16 })],
    ["wrong magic", bundle({ magic: "GNMX" })],
  ]) {
    assert.deepEqual(await load(named(content)), refused, name);
  }
});

test("size, version and magic each refuse even when the hash matches", async () => {
  const trusting = { files: { ...files, saveRules: trustingSaves } };
  assert.deepEqual(await load(bundle(), trusting), reachedCore, "all four match");
  for (const [name, content] of [
    ["one byte short", bundle({ size: SIZE - 1 })],
    ["version 2", bundle({ version: 2 })],
    ["wrong magic", bundle({ magic: "GNMX" })],
  ]) {
    assert.deepEqual(await load(named(content), trusting), refused, name);
  }
});

test("a build without the module says the core is not installed", async () => {
  assert.deepEqual(await load(named(bundle()), { files: hostFiles }),
    { code: "unsupported", detail: "the Neo Geo core is not installed" });
});
