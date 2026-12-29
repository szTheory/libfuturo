// SPDX-License-Identifier: Apache-2.0
// NES in the player with the built module: PAL cartridges play, and a battery
// save written by the earlier core (Nesturbator 0.1.38) continues.
//
// Needs the release build: scripts/play-web.sh --build-only.
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { createSaveRecord, saveKey, sha256Hex } from "../../examples/browser-player/saves.mjs";
import { restoreAcrossBuilds } from "../../examples/browser-player/states.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { ROOT, buildFixtures } from "./fixtures.mjs";

const folder = join(ROOT, "build/browser-player/dist");
const skip = !existsSync(join(folder, "libfuturo-nes.mjs"))
  && "build the release folder first: scripts/play-web.sh --build-only";

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const files = {
  saveRules: url("saves.mjs"),
  pacing: url("pacing.mjs"),
  coreProtocol: url("core-protocol.mjs"),
  host: url("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
  nes: { module: "libfuturo-nes.mjs", wasm: "libfuturo-nes.wasm" },
};

const fixtures = skip ? null : buildFixtures();
const asFile = (name, bytes) =>
  ({ name, size: bytes.length, arrayBuffer: async () => bytes.slice().buffer });
const fixture = name => new Uint8Array(readFileSync(fixtures[name]));

function makeStore() {
  const entries = new Map();
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  return {
    entries, keyOf,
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
  const player = createPlayer(page.canvas, {
    assetBase: pathToFileURL(`${folder}/`).href,
    files,
    saveStore: store,
    saveLock: async () => ({ release() {} }),
    saveIntervalMs: 100000,
  });
  return { page, player };
}

// A PAL cartridge is named by an NES 2.0 header, or by a region in the file name
// when the header is the older iNES 1, which has no reliable place to say it.
test("PAL cartridges play as PAL", { skip }, async () => {
  // NES 2.0 byte 12: 1 is PAL.
  const declared = fixture("palNes2");
  declared[12] = 1;
  for (const [bytes, file] of [[declared, "game.nes"], [fixture("battery"), "game (Europe).nes"]]) {
    const { player } = open();
    try {
      const result = await player.load(asFile(file, bytes));
      assert.equal(result.region, "pal", file);
    } finally {
      player.destroy();
    }
  }
});

test("an MMC1 battery save from Nesturbator 0.1.38 continues", { skip }, async () => {
  const content = fixture("battery");
  const key = saveKey("libfuturo", await sha256Hex(content));
  // The golden span 0.1.38 wrote for this generated cartridge: one boot.
  const golden = new Uint8Array(readFileSync(fixtures.goldenSave));
  const store = makeStore();
  await store.write(key, await createSaveRecord({
    key, payload: golden, saveFormat: "nesturbator-save-ram-v1", extentBytes: golden.length,
    provenance: {
      coreVersion: "0.1.38", buildId: "earlier-build", profileId: "nesturbator-ntsc-v1",
      configurationId: "nesturbator-default", apiRevision: 1, behaviourRevision: 26,
    },
  }), null);

  // The counter the cartridge reaches after the same run, with and without the
  // earlier save: the difference is what the save carried over.
  const reached = async saves => {
    const { page, player } = open(saves);
    try {
      const result = await player.load(asFile("battery.nes", content));
      await settle();
      page.ticks(60);
      await settle();
      assert.deepEqual(await player.flushSave(), { ok: true });
      return { state: result.saveState, saved: saves.entries.get(saves.keyOf(key)).payload };
    } finally {
      player.destroy();
      await settle();
    }
  };
  const restored = await reached(store);
  const fresh = await reached(makeStore());
  assert.equal(restored.state, "restored");
  assert.equal(fresh.state, "fresh");
  assert.equal(restored.saved.length, golden.length);
  assert.equal(restored.saved[0], fresh.saved[0] + golden[0]);
});

// Snapshots the 0.9.0 release captured from the generated cartridges.
test("save states from the 0.9.0 release load in this build", { skip }, async () => {
  for (const [rom, state, name] of [
    ["nesInput", "state-nesturbator-0.1.38.bin", "game.nes"],
    ["input", "state-muhtari-0.9.0.bin", "game.a78"],
  ]) {
    const old = new Uint8Array(readFileSync(join(ROOT, "tests/web-module/fixtures", state)));
    const { player } = open();
    try {
      const content = fixture(rom);
      await player.load(asFile(name, content));
      await settle();
      assert.equal((await player.restoreState(old)).ok, false, `${state}: refused as it is`);
      assert.equal((await restoreAcrossBuilds(player, old)).ok, true, state);
      const now = (await player.captureState()).bytes;
      // Past the headers the machine is the one that was saved.
      const header = new DataView(old.buffer).getUint32(12, true);
      const from = header === 388 ? header + 64 : header;
      assert.deepEqual(now.subarray(from), old.subarray(from), state);
    } finally {
      player.destroy();
    }
  }
});
