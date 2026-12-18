// SPDX-License-Identifier: Apache-2.0
// Drives the built wasm bridge in Node. Run scripts/play-web.sh --build-only
// first.
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

import { buildFixtures, ROOT } from "../fixtures.mjs";

const glue = join(ROOT, "build/browser-player/dist/libfuturo-a7800.mjs");
const nesGlue = join(ROOT, "build/browser-player/dist/libfuturo-nes.mjs");

export const fixtures = buildFixtures();
export const cartridge = async name => new Uint8Array(await readFile(fixtures[name]));

async function open(gluePath) {
  assert.ok(existsSync(gluePath), "run scripts/play-web.sh --build-only first");
  const { default: create } = await import(pathToFileURL(gluePath).href);
  const module = await create();
  assert.equal(module._lfweb_create(), 0);

  return {
    module,
    load(bytes) {
      const pointer = module._malloc(bytes.length || 1);
      assert.ok(pointer);
      module.HEAPU8.set(bytes, pointer);
      const status = module._lfweb_load(pointer, bytes.length);
      module._free(pointer);
      return status;
    },
    // Holds the buttons for some frames and returns the last picture.
    run(buttons, frames = 3) {
      for (let frame = 0; frame < frames; frame += 1) {
        assert.ok(module._lfweb_advance(buttons) >= 0, `advance(${buttons}) failed`);
      }
      const start = module._lfweb_video();
      const bytes = module._lfweb_width() * module._lfweb_height() * 4;
      return Buffer.from(module.HEAPU8.slice(start, start + bytes));
    },
    // Copies the live media span out of wasm memory.
    copyMedia() {
      const status = module._lfweb_media_copy();
      if (status !== 0) return { status };
      const extent = module._lfweb_media_extent();
      const start = module._lfweb_media();
      return {
        status,
        extent,
        generation: module._lfweb_media_generation(),
        identity: module.UTF8ToString(module._lfweb_media_identity()),
        bytes: Buffer.from(module.HEAPU8.slice(start, start + extent)),
      };
    },
    // Imports bytes into the instance through the identity cached by copyMedia.
    importMedia(bytes) {
      const pointer = module._malloc(bytes.length || 1);
      assert.ok(pointer);
      module.HEAPU8.set(bytes, pointer); // re-read after _malloc: memory can grow
      const status = module._lfweb_media_import(pointer, bytes.length);
      module._free(pointer);
      return status;
    },
  };
}

export async function openCore() {
  return open(glue);
}

export async function openNesCore() {
  return open(nesGlue);
}
