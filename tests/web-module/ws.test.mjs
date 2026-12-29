// SPDX-License-Identifier: Apache-2.0
// WonderSwan and WonderSwan Color in the player, with the built module and the
// pinned AweBird source's authored cartridges: both models play, battery saves
// come back, there are no save states, and both direction pads are reachable.
//
// Needs the module: scripts/build-web-awebird.sh. LF_WS_MODULE names its
// folder; without it the release build's folder is used if present.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import { createPlayer, gamepadBits, keyboardBits } from "../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { ROOT } from "./fixtures.mjs";

const named = process.env.LF_WS_MODULE;
const folder = named ? resolve(named) : join(ROOT, "build/browser-player/awebird");
// A folder that was named must hold the module; only the default may be absent.
const skip = !named && !existsSync(join(folder, "libfuturo-ws.mjs"))
  && "build the module first: scripts/build-web-awebird.sh";

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const asset = { module: "libfuturo-ws.mjs", wasm: "libfuturo-ws.wasm" };
const files = {
  saveRules: url("saves.mjs"),
  pacing: url("pacing.mjs"),
  coreProtocol: url("core-protocol.mjs"),
  host: url("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
  ws: asset,
  wsc: asset,
};

function cartridge(tool, ...extra) {
  const work = mkdtempSync(join(tmpdir(), "libfuturo-ws-"));
  try {
    const path = join(work, "cartridge");
    execFileSync("python3", ["-B", join(folder, "source/tools", tool), path, ...extra],
      { timeout: 60_000 });
    return new Uint8Array(readFileSync(path));
  } finally {
    rmSync(work, { recursive: true, force: true });
  }
}

const asFile = (name, bytes) =>
  ({ name, size: bytes.length, arrayBuffer: async () => bytes.slice().buffer });

function makeStore() {
  const entries = new Map();
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  return {
    entries,
    async read(key) { return structuredClone(entries.get(keyOf(key)) ?? null); },
    async write(key, record, expectedRevision) {
      if ((entries.get(keyOf(key))?.revision ?? null) !== (expectedRevision ?? null)) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.set(keyOf(key), structuredClone(record));
      return { status: "saved", revision: record.revision };
    },
  };
}

function open(store = makeStore()) {
  const page = installPage();
  const held = new Set();
  const player = createPlayer(page.canvas, {
    assetBase: pathToFileURL(`${folder}/`).href,
    files,
    saveStore: store,
    saveLock: async name => {
      if (held.has(name)) return null;
      held.add(name);
      return { release: () => held.delete(name) };
    },
    legacyIndexedDB: null,
    saveIntervalMs: 1e9,
  });
  return { page, player, store };
}

async function play(session, name, rom) {
  const result = await session.player.load(asFile(name, rom));
  await settle();
  session.page.ticks(60);
  await settle();
  return result;
}

test("both models play their cartridges, without save states", { skip }, async () => {
  for (const [name, tool] of [
    ["mono.ws", "generate-diagnostic.py"], ["color.wsc", "generate-color-diagnostic.py"],
  ]) {
    const session = open();
    const result = await play(session, name, cartridge(tool));
    assert.equal(result.system, name.split(".")[1]);
    assert.equal(result.saveState, "none", name);
    assert.equal(result.provenance.coreId, "awebird");
    assert.deepEqual([result.geometry.width, result.geometry.height], [224, 144]);
    assert.equal((await session.player.captureState()).code, "unsupported", name);
    session.player.destroy();
    await settle();
  }
});

test("a battery save is written and given back", { skip }, async () => {
  const rom = cartridge("generate-type2-sram.py");
  const store = makeStore();
  // What the cartridge leaves in its save, read from a first visit of its own.
  const probe = open();
  await play(probe, "battery.ws", rom);
  await probe.player.flushSave();
  const reference = probe.player.exportSave().bytes;
  assert.ok(reference.some(byte => byte !== reference[0]), "the guest wrote its save");
  probe.player.destroy();
  await settle();
  for (const saveState of ["fresh", "restored"]) {
    const session = open(store);
    const result = await play(session, "battery.ws", rom);
    assert.equal(result.saveState, saveState);
    assert.equal(result.saveFormat, "ws-cartridge-sram-v1");
    // Autosave may already have stored it, so the flush can have nothing left.
    await session.player.flushSave();
    session.player.destroy();
    await settle();
    const [record] = [...store.entries.values()].filter(row => row.kind === "battery");
    assert.equal(record.payload.length, 32768);
    assert.deepEqual(record.payload, reference, saveState);
  }
});

test("the X pad is the arrows and left stick, the Y pad W, D, S, A and the right stick", () => {
  assert.equal(keyboardBits(["ArrowUp", "ArrowRight", "ArrowDown", "ArrowLeft"], "ws"), 0xf0);
  assert.equal(keyboardBits(["KeyW", "KeyD", "KeyS", "KeyA"], "wsc"), 0x0f);
  assert.equal(keyboardBits(["KeyX", "KeyZ", "Enter"], "ws"), 0xe00);
  const pad = axes => [{ connected: true, mapping: "standard", axes,
    buttons: Array.from({ length: 17 }, () => ({ pressed: false })) }];
  assert.equal(gamepadBits(pad([0, 0, 0, -1]), "ws"), 0x1);
  assert.equal(gamepadBits(pad([0, 0, 1, 0]), "ws"), 0x2);
  assert.equal(gamepadBits(pad([-1, 0, 0, 1]), "wsc"), 0x80 | 0x4);
  assert.equal(gamepadBits(pad([0, 0, -1, -1]), "nes"), 0);
});
