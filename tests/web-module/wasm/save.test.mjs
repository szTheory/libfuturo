// SPDX-License-Identifier: Apache-2.0
// Battery media copy and import through the built NES bridge, plus the
// no-battery refusal for the 7800 bridge.
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import { fixtures, cartridge, openCore, openNesCore } from "./harness.mjs";

// lf_status values.
const OK = 0;
const INVALID = 1;
const UNSUPPORTED = 2;

// Nesturbator oracle literals (tests/nesturbator_save_oracle.h).
const EXTENT = 8192;
const IDENTITY = "nesturbator-save-ram-v1";
const COMMITTED = 0x03;
const CONTINUATION = 0x04;

const golden = async () =>
  new Uint8Array(await readFile(fixtures.goldenSave));

function assertSpan(bytes, first) {
  assert.equal(bytes.length, EXTENT);
  assert.equal(bytes[0], first);
  for (let index = 1; index < bytes.length; index += 1) {
    assert.equal(bytes[index], 0, `byte ${index}`);
  }
}

test("the tracked golden save is an 8192-byte committed span", async () => {
  assertSpan(await golden(), COMMITTED);
});

test("media copy reads the NES battery span after a few frames", async () => {
  const core = await openNesCore();
  assert.equal(core.load(await cartridge("battery")), OK);
  core.run(0, 3);
  const media = core.copyMedia();
  assert.equal(media.status, OK);
  assert.equal(media.extent, EXTENT);
  assert.equal(media.identity, IDENTITY);
  assert.ok(media.generation >= 3, `generation ${media.generation}`);
  assertSpan(media.bytes, COMMITTED);
});

test("copy-then-import on a fresh instance continues the span", async () => {
  const core = await openNesCore();
  assert.equal(core.load(await cartridge("battery")), OK);
  // The bridge caches the live identity and extent from this instance.
  const media = core.copyMedia();
  assert.equal(media.status, OK);
  // Import is legal before the first advance on this instance.
  assert.equal(core.importMedia(await golden()), OK);
  core.run(0, 1);
  const continued = core.copyMedia();
  assert.equal(continued.status, OK);
  assertSpan(continued.bytes, CONTINUATION);
});

test("an import without a cached copy is refused", async () => {
  const core = await openNesCore();
  assert.equal(core.load(await cartridge("battery")), OK);
  assert.equal(core.importMedia(await golden()), INVALID);
});

test("an import after an advance is refused", async () => {
  const core = await openNesCore();
  assert.equal(core.load(await cartridge("battery")), OK);
  assert.equal(core.copyMedia().status, OK);
  core.run(0, 1);
  assert.equal(core.importMedia(await golden()), INVALID);
});

test("an import of the wrong size is refused", async () => {
  const core = await openNesCore();
  assert.equal(core.load(await cartridge("battery")), OK);
  assert.equal(core.copyMedia().status, OK);
  const short = (await golden()).slice(0, EXTENT - 1);
  assert.equal(core.importMedia(short), INVALID);
});

test("a cartridge without battery media reports LF_UNSUPPORTED", async () => {
  const core = await openCore();
  assert.equal(core.load(await cartridge("input")), OK);
  const media = core.copyMedia();
  assert.equal(media.status, UNSUPPORTED);
});
