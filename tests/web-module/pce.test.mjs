// SPDX-License-Identifier: Apache-2.0
// TurboGrafx-16 and PC Engine in the player, with DuoSpool's published module
// and its authored 0BSD test card: HuCards play, nothing is saved, and
// refusals say why.
//
// Needs the module: scripts/build-web-duospool.sh. LF_PCE_MODULE names its
// folder; without it the release build's folder is used if present.
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import { createPlayer, SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { ROOT } from "./fixtures.mjs";

const named = process.env.LF_PCE_MODULE;
const folder = named ? resolve(named) : join(ROOT, "build/browser-player/duospool");
// A folder that was named must hold the module; only the default may be absent.
// The module is wasm64; Node ships WebAssembly memory64 from version 24.
const skip = Number(process.versions.node.split(".")[0]) < 24 ? "needs Node 24 or newer (memory64)"
  : !named && !existsSync(join(folder, "libfuturo-pce.mjs"))
    && "build the module first: scripts/build-web-duospool.sh";

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const files = {
  saveRules: url("saves.mjs"),
  pacing: url("pacing.mjs"),
  coreProtocol: url("core-protocol.mjs"),
  host: url("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
  pce: { module: "libfuturo-pce.mjs", wasm: "libfuturo-pce.wasm" },
};

const card = () => new Uint8Array(readFileSync(join(folder, "test-cards/controls.pce")));
const asFile = (name, bytes) =>
  ({ name, size: bytes.length, arrayBuffer: async () => bytes.slice().buffer });

function open() {
  const page = installPage();
  const writes = [];
  const player = createPlayer(page.canvas, {
    assetBase: pathToFileURL(`${folder}/`).href,
    files,
    saveStore: { read: async () => null, write: async (...args) => { writes.push(args); } },
    saveLock: async () => ({ release() {} }),
    legacyIndexedDB: null,
    saveIntervalMs: 1e9,
  });
  return { page, player, writes };
}

test("a HuCard plays on the console its name says, with no save and no save states",
  { skip }, async () => {
    for (const [file, configuration] of [
      ["card.pce", "duospool-hucard-default"],
      ["card (Japan).pce", "duospool-hucard-pc-engine"],
    ]) {
      const session = open();
      const result = await session.player.load(asFile(file, card()));
      await settle();
      session.page.ticks(30);
      await settle();
      assert.equal(result.system, "pce", file);
      assert.equal(result.saveState, "none", file);
      assert.deepEqual([result.geometry?.width, result.geometry?.height], [256, 240]);
      assert.equal(result.provenance.configurationId, configuration, file);
      assert.equal((await session.player.captureState()).code, "unsupported", file);
      assert.equal(session.writes.length, 0, file);
      session.player.destroy();
      await settle();
    }
  });

test("a HuCard of the wrong size is refused and says which sizes load", { skip }, async () => {
  const session = open();
  await assert.rejects(session.player.load(asFile("card.pce", card().slice(0, 64 * 1024))),
    error => error.detail === "its size must be 128, 256, 384, 512, 768 or 1024 KiB");
  await assert.rejects(session.player.load(asFile("card.pce", new Uint8Array(SYSTEMS.pce.maxBytes + 1))),
    error => error.detail === "the file is too large");
  session.player.destroy();
});

// The module's i64 pointers and the player's button bits, without the player.
test("the pad bits reach the card", { skip }, async () => {
  const { default: create } = await import(pathToFileURL(join(folder, "libfuturo-pce.mjs")).href);
  const module = await create({
    locateFile: file => join(folder, file.endsWith(".wasm") ? "libfuturo-pce.wasm" : file),
  });
  assert.equal(module._lfweb_create(0, 0), 0);
  const bytes = card();
  const pointer = module._malloc(bytes.length);
  module.HEAPU8.set(bytes, pointer);
  assert.equal(module._lfweb_load(pointer, bytes.length), 0);
  const picture = buttons => {
    for (let frame = 0; frame < 4; frame += 1) assert.ok(module._lfweb_advance(buttons) >= 0);
    const start = module._lfweb_video();
    return Buffer.from(module.HEAPU8.slice(start, start + 4)).toString("hex");
  };
  for (let frame = 0; frame < 20; frame += 1) module._lfweb_advance(0);
  const idle = picture(0);
  const seen = new Set([idle]);
  for (const bits of Object.values(SYSTEMS.pce.bits)) {
    seen.add(picture(bits));
    picture(0);
  }
  assert.equal(seen.size, 9, "each of the eight buttons shows its own colour");
});
