// SPDX-License-Identifier: Apache-2.0
// The one refusal reason the player works out itself: the Neo Geo Pocket Color
// cartridge size. Every byte is generated; no BIOS, cartridge or module is
// needed.
import assert from "node:assert/strict";
import test from "node:test";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { catalogs } from "../../examples/browser-player/locale.mjs";
import { installPage } from "./fake-dom.mjs";

const SIZE_REASON = "its size must be 512 KiB or 1, 2 or 4 MiB";

test("the size reason is translated", () => {
  for (const [language, catalog] of Object.entries(catalogs)) assert.ok(catalog[SIZE_REASON], language);
});

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const BIOS_BYTES = 65536;

// The package the desktop shell builds around one cartridge.
function packageOf(cartridge) {
  const bytes = new Uint8Array(16 + BIOS_BYTES + cartridge.length);
  bytes.set([..."GSPK"].map(letter => letter.charCodeAt(0)));
  const view = new DataView(bytes.buffer);
  view.setUint32(4, 1, true);
  view.setUint32(8, BIOS_BYTES, true);
  view.setUint32(12, cartridge.length, true);
  bytes.set(cartridge, 16 + BIOS_BYTES);
  return bytes;
}

// Load a cartridge through a core that refuses it, and return the refusal.
async function refusalOf(size) {
  const page = installPage();
  globalThis.fakeNgpc = { loadStatus: 2 };
  globalThis.lfNgpcPackage = async cartridge => ({ ok: true, bytes: packageOf(cartridge) });
  const player = createPlayer(page.canvas, {
    assetBase: new URL("fake-glue/", import.meta.url).href,
    files: {
      saveRules: url("saves.mjs"),
      pacing: url("pacing.mjs"),
      coreProtocol: url("core-protocol.mjs"),
      host: url("in-process-host.mjs"),
      workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
      ngpc: { module: "libfuturo-ngpc.mjs", wasm: "libfuturo-ngpc.wasm" },
    },
    legacyIndexedDB: null,
  });
  const bytes = new Uint8Array(size);
  try {
    await player.load({ name: "made-up.ngc", size, arrayBuffer: async () => bytes.slice().buffer });
  } catch (error) {
    return { code: error.code, detail: error.detail };
  } finally {
    player.destroy();
    delete globalThis.lfNgpcPackage;
  }
  assert.fail("the cartridge loaded");
}

test("a cartridge of the wrong size is refused with the size rule", async () => {
  for (const size of [131072, 524288 - 1, 524288 + 1]) {
    assert.deepEqual(await refusalOf(size), { code: "unsupported", detail: SIZE_REASON }, String(size));
  }
});

test("a cartridge of a loadable size gets no invented reason", async () => {
  assert.deepEqual(await refusalOf(524288),
    { code: "unsupported", detail: "this cartridge type is not supported" });
});
