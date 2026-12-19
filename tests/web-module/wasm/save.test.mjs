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

// 7800 play configurations. The literals below mirror
// tests/installed-consumer/muhtari_save_oracle.h: the EEPROM write at
// aggregate 0x6800 with HSC moves to 0x6000 once the leading 2,048 HSC bytes
// are absent.
const SAVEKEY_EXTENT = 32768;
const HSC_SAVEKEY_EXTENT = 34816;
const HSC_BYTES = 0x800;
const HSC_LOW = 0x0100;
const HSC_HIGH = 0x0101;
const EEPROM_LOW_WITH_HSC = 0x6800;
const EEPROM_HIGH_WITH_HSC = 0x6801;
const EEPROM_LOW = EEPROM_LOW_WITH_HSC - HSC_BYTES;
const EEPROM_HIGH = EEPROM_HIGH_WITH_HSC - HSC_BYTES;
const BATTERY_IDENTITY = "muhtari-battery-v1";

const SAVEKEY_PLAY = {
  profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-play-savekey",
};
const NTSC_PLAY = { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-play" };
const PAL_SAVEKEY_PLAY = {
  profile: "muhtari-pal-v1", configuration: "muhtari-pal-play-savekey",
};

function matchesSaveKeyOracle(bytes, counter) {
  if (bytes.length !== SAVEKEY_EXTENT) return false;
  for (let index = 0; index < SAVEKEY_EXTENT; index += 1) {
    if (index === EEPROM_LOW) {
      if (bytes[index] !== counter) return false;
    } else if (index === EEPROM_HIGH) {
      if (bytes[index] !== 0) return false;
    } else if (bytes[index] !== 0xFF) {
      return false;
    }
  }
  return true;
}

function matchesHscSaveKeyOracle(bytes, counter) {
  if (bytes.length !== HSC_SAVEKEY_EXTENT) return false;
  for (let index = 0; index < HSC_SAVEKEY_EXTENT; index += 1) {
    if (index === HSC_LOW || index === EEPROM_LOW_WITH_HSC) {
      if (bytes[index] !== counter) return false;
    } else if (index === HSC_HIGH || index === EEPROM_HIGH_WITH_HSC) {
      if (bytes[index] !== 0) return false;
    } else if (bytes[index] !== 0xFF) {
      return false;
    }
  }
  return true;
}

// Advances until the copied span matches the 1/1 oracle, mirroring the native
// muhtari_save.c progress probe.
function advanceUntil(core, extent, matches, maxFrames = 600) {
  for (let frame = 0; frame < maxFrames; frame += 1) {
    const media = core.copyMedia();
    if (media.status === OK && media.extent === extent && matches(media.bytes, 1)) {
      return media;
    }
    assert.ok(core.module._lfweb_advance(0) >= 0, `frame ${frame}`);
  }
  return null;
}

test("a SaveKey-only play game copies a 32768-byte span at 0x6000", async () => {
  const core = await openCore(SAVEKEY_PLAY);
  assert.equal(core.load(await cartridge("saveKeyOnly")), OK);
  const media = advanceUntil(core, SAVEKEY_EXTENT, matchesSaveKeyOracle);
  assert.ok(media, "reached the SaveKey-only oracle");
  assert.equal(media.identity, BATTERY_IDENTITY);
});

test("a SaveKey-only play game imports the exact 32768-byte span", async () => {
  const core = await openCore(SAVEKEY_PLAY);
  assert.equal(core.load(await cartridge("saveKeyOnly")), OK);
  const fresh = core.copyMedia();
  assert.equal(fresh.status, OK);
  assert.equal(fresh.extent, SAVEKEY_EXTENT);
  assert.equal(fresh.identity, BATTERY_IDENTITY);
  assert.equal(core.importMedia(fresh.bytes), OK);
  const media = advanceUntil(core, SAVEKEY_EXTENT, matchesSaveKeyOracle);
  assert.ok(media, "continued to the oracle after import");
});

test("an HSC plus SaveKey play game copies the 34816-byte span", async () => {
  const core = await openCore(SAVEKEY_PLAY);
  assert.equal(core.load(await cartridge("saveKey")), OK);
  const media = advanceUntil(core, HSC_SAVEKEY_EXTENT, matchesHscSaveKeyOracle);
  assert.ok(media, "reached the HSC plus SaveKey oracle");
  assert.equal(media.identity, BATTERY_IDENTITY);
});

test("an HSC-only game refuses media copy and import under the play config", async () => {
  const core = await openCore(NTSC_PLAY);
  assert.equal(core.load(await cartridge("hscOnly")), OK);
  // No SaveKey device, so the copy refuses and nothing is cached for import.
  assert.equal(core.copyMedia().status, UNSUPPORTED);
  // The bridge refuses an import with no cached identity from a copy; either
  // way the HSC-only game never imports.
  assert.notEqual(core.importMedia(Buffer.alloc(SAVEKEY_EXTENT)), OK);
});

test("the PAL SaveKey play configuration copies the same span", async () => {
  const core = await openCore(PAL_SAVEKEY_PLAY);
  assert.equal(core.load(await cartridge("saveKeyOnly")), OK);
  const media = advanceUntil(core, SAVEKEY_EXTENT, matchesSaveKeyOracle);
  assert.ok(media, "reached the PAL SaveKey-only oracle");
  assert.equal(media.identity, BATTERY_IDENTITY);
});
