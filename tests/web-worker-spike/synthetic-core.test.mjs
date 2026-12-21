// SPDX-License-Identifier: Apache-2.0
// Static completeness test for the synthetic core: every _lfweb_* symbol the
// shipped in-process host calls must exist on the core object and in its source,
// and the glue helpers the host writes strings through must exist too. This is
// the cheap, deterministic guard that keeps a headed gate from failing on a
// missing symbol (24-RESEARCH Finding 6, Pitfall 3).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { fileURLToPath } from "node:url";

import create from "./synthetic-core.mjs";

const HOST_SOURCE = readFileSync(fileURLToPath(new URL(
  "../../examples/browser-player/in-process-host.mjs", import.meta.url)), "utf8");
const CORE_SOURCE = readFileSync(fileURLToPath(new URL(
  "./synthetic-core.mjs", import.meta.url)), "utf8");

// The underscore is part of the symbol name; `[a-z0-9]+` would stop at the first
// underscore and extract only prefixes.
const SYMBOLS = [...new Set(HOST_SOURCE.match(/_lfweb_[a-z0-9_]+/g) ?? [])].sort();

test("the host calls a substantial _lfweb_* surface", () => {
  assert.ok(SYMBOLS.length >= 20, `only found ${SYMBOLS.length} host symbols: ${SYMBOLS.join(", ")}`);
});

test("every host _lfweb_* symbol appears in the synthetic core source", () => {
  for (const symbol of SYMBOLS) {
    assert.ok(CORE_SOURCE.includes(symbol), `synthetic-core.mjs is missing ${symbol}`);
  }
});

test("the core exposes every host symbol plus the glue helpers", async () => {
  const core = await create();
  for (const helper of ["HEAPU8", "HEAP16", "UTF8ToString", "lengthBytesUTF8",
    "stringToUTF8", "_malloc", "_free"]) {
    assert.ok(helper in core, `the core is missing ${helper}`);
  }
  for (const symbol of SYMBOLS) {
    assert.equal(typeof core[symbol], "function", `the core is missing ${symbol}`);
  }
  assert.ok(core.HEAP16 instanceof Int16Array, "HEAP16 is not an Int16Array");
  assert.equal(core.HEAP16.buffer, core.HEAPU8.buffer, "HEAP16 does not view HEAPU8's buffer");
});

test("the core returns the fake-glue constants the host reads", async () => {
  const core = await create();
  assert.equal(core._lfweb_advance(), 800);
  assert.equal(core._lfweb_audio(), 4096);
  assert.equal(core._lfweb_video(), 0);
  assert.equal(core._lfweb_width(), 4);
  assert.equal(core._lfweb_height(), 2);
  assert.equal(core._lfweb_par_num(), 6);
  assert.equal(core._lfweb_par_den(), 7);
  assert.equal(core._lfweb_media_copy(), 2);
  assert.equal(core._lfweb_audio_rate(), 48000);
  assert.equal(core._lfweb_api_revision(), 8);
  assert.equal(core._lfweb_behavior_revision(), 9);
  assert.equal(core._lfweb_fps_num(), 39375000);
  assert.equal(core._lfweb_fps_den(), 656711);
});

test("the core writes and reads strings through its own heap", async () => {
  const core = await create();
  const pointer = core._malloc(core.lengthBytesUTF8("synthetic-play") + 1);
  assert.ok(Number.isInteger(pointer) && pointer > 0, `_malloc returned ${pointer}`);
  core.stringToUTF8("synthetic-play", pointer, core.lengthBytesUTF8("synthetic-play") + 1);
  assert.equal(core.UTF8ToString(pointer), "synthetic-play");
  core._free(pointer);
  assert.equal(core.UTF8ToString(core._lfweb_core_id()), "synthetic");
});

test("_lfweb_create records the requested profile and configuration", async () => {
  const core = await create();
  const write = text => {
    const size = core.lengthBytesUTF8(text) + 1;
    const pointer = core._malloc(size);
    core.stringToUTF8(text, pointer, size);
    return pointer;
  };
  const profile = write("synthetic-ntsc-v1");
  const configuration = write("synthetic-play-savekey");
  assert.equal(core._lfweb_create(profile, configuration), 0);
  assert.equal(core.UTF8ToString(core._lfweb_profile_id()), "synthetic-ntsc-v1");
  assert.equal(core.UTF8ToString(core._lfweb_configuration_id()), "synthetic-play-savekey");
});
