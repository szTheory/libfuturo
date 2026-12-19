// SPDX-License-Identifier: Apache-2.0
// Loading and refusals through the built bridge.
import assert from "node:assert/strict";
import test from "node:test";

import { cartridge, openCore, openNesCore } from "./harness.mjs";

// lf_status values.
const OK = 0;
const INVALID = 1;
const UNSUPPORTED = 2;
const LIMIT = 3;

// A project-authored minimal NROM image: NES 1.0 header, one 16 KiB PRG bank,
// zero CHR banks (CHR RAM), mapper 0. The program disables rendering and loops,
// so one frame produces the reset backdrop and no sound.
function nrom() {
  const header = 16;
  const prg = 16 * 1024;
  const image = new Uint8Array(header + prg);
  image.set([0x4E, 0x45, 0x53, 0x1A], 0); // "NES" 0x1A
  image[4] = 1; // one 16 KiB PRG bank
  image[5] = 0; // CHR RAM
  image[6] = 0; // mapper 0, no battery
  image[7] = 0;
  const program = [
    0x78, // SEI
    0xD8, // CLD
    0xA9, 0x00, // LDA #$00
    0x8D, 0x00, 0x20, // STA $2000 (NMI off)
    0x8D, 0x01, 0x20, // STA $2001 (rendering off)
    0x4C, 0x0A, 0x80, // JMP $800A
  ];
  image.set(program, header);
  // Reset/NMI/IRQ vectors all point at the program start.
  image.set([0x00, 0x80, 0x00, 0x80, 0x00, 0x80], header + prg - 6);
  return image;
}

test("the console's pixel aspect comes from the core", async () => {
  const core = await openCore();
  assert.equal(core.module._lfweb_par_num(), 6);
  assert.equal(core.module._lfweb_par_den(), 7);
});

test("the NES profile is 256x240 RGB24 at the core cadence", async () => {
  const core = await openNesCore();
  assert.equal(core.module._lfweb_width(), 256);
  assert.equal(core.module._lfweb_height(), 240);
  assert.equal(core.module._lfweb_fps_num(), 39375000);
  assert.equal(core.module._lfweb_fps_den(), 655171);
  assert.equal(core.module._lfweb_par_num(), 8);
  assert.equal(core.module._lfweb_par_den(), 7);
  assert.equal(core.module._lfweb_audio_rate(), 48000);
});

test("a NES cartridge loads, advances and presents a full RGBA picture", async () => {
  const core = await openNesCore();
  assert.equal(core.load(nrom()), OK);
  const samples = core.module._lfweb_advance(0);
  assert.ok(samples >= 0, `advance returned ${samples}`);
  const start = core.module._lfweb_video();
  const width = core.module._lfweb_width();
  const height = core.module._lfweb_height();
  const picture = Buffer.from(
    core.module.HEAPU8.slice(start, start + width * height * 4));
  assert.equal(width, 256);
  assert.equal(height, 240);
  assert.equal(picture.length, 256 * 240 * 4);
  assert.equal(picture[3], 0xFF, "the RGB24 path writes an opaque alpha");
});

test("battery and NES 2.0 cartridges load and advance", async () => {
  const battery = await openNesCore();
  assert.equal(battery.load(await cartridge("battery")), OK);
  assert.ok(battery.module._lfweb_advance(0) > 0, "the battery frame has samples");

  const nes2 = await openNesCore();
  assert.equal(nes2.load(await cartridge("nes2Byte15")), OK);
  assert.ok(nes2.module._lfweb_advance(0) >= 0);
  const start = nes2.module._lfweb_video();
  const picture = Buffer.from(
    nes2.module.HEAPU8.slice(start, start + 256 * 240 * 4));
  assert.equal(picture.length, 256 * 240 * 4);
});

test("PAL and unsupported cartridges are refused", async () => {
  for (const name of ["pal", "palNes2", "unsupported"]) {
    const core = await openNesCore();
    assert.equal(core.load(await cartridge(name)), INVALID, name);
  }
});

test("the generated NES control fixture produces sound", async () => {
  const core = await openNesCore();
  assert.equal(core.load(await cartridge("nesInput")), OK);
  let samples = 0;
  let nonzero = 0;
  // The pulse channel fills a full frame; the first unit may be short.
  for (let frame = 0; frame < 3 && nonzero === 0; frame += 1) {
    samples = core.module._lfweb_advance(0);
    const audio = core.module.HEAP16;
    const at = core.module._lfweb_audio() / 2;
    for (let index = 0; index < samples; index += 1) {
      if (audio[at + index] !== 0) nonzero += 1;
    }
  }
  assert.ok(samples > 0 && nonzero > 0, `no PCM in ${samples} samples`);
});



test("bad cartridges are refused and a good one then loads", async () => {
  const core = await openCore();
  const good = await cartridge("input");

  const pal = good.slice();
  pal[57] |= 1;
  assert.equal(core.load(pal), UNSUPPORTED, "PAL header");

  assert.equal(core.load(good.slice(0, 1000)), INVALID, "truncated");
  // Fixed pseudo-random bytes of a size no cartridge has.
  let seed = 1;
  const noise = Uint8Array.from({ length: 1000 }, () => {
    seed = (seed * 48271) % 2147483647;
    return seed & 0xFF;
  });
  assert.equal(core.load(noise), INVALID, "random bytes");
  assert.equal(core.load(new Uint8Array(1048705)), LIMIT, "oversize");

  assert.equal(core.load(good), OK);
  core.run(0);
});

const NTSC_PLAY = { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-play" };
const PAL_PLAY = { profile: "muhtari-pal-v1", configuration: "muhtari-pal-play" };

test("a play configuration loads, advances, and reports the requested ids", async () => {
  const core = await openCore(NTSC_PLAY);
  assert.equal(core.load(await cartridge("input")), OK);
  const samples = core.module._lfweb_advance(0);
  assert.ok(samples >= 0, `advance returned ${samples}`);
  const start = core.module._lfweb_video();
  const width = core.module._lfweb_width();
  const height = core.module._lfweb_height();
  assert.equal(width, 320);
  assert.equal(height, 242);
  const picture = Buffer.from(
    core.module.HEAPU8.slice(start, start + width * height * 4));
  assert.equal(picture.length, 320 * 242 * 4);
  assert.equal(picture[3], 0xFF, "the INDEX8 path writes an opaque alpha");
  assert.equal(core.module.UTF8ToString(core.module._lfweb_profile_id()),
    "muhtari-ntsc-v2");
  assert.equal(core.module.UTF8ToString(core.module._lfweb_configuration_id()),
    "muhtari-ntsc-play");
});

test("a PAL play configuration presents the PAL geometry and audio bound", async () => {
  const core = await openCore(PAL_PLAY);
  assert.equal(core.module._lfweb_width(), 320);
  assert.equal(core.module._lfweb_height(), 292);
  assert.equal(core.module._lfweb_fps_num(), 3546894);
  assert.equal(core.module._lfweb_fps_den(), 71051);
  assert.equal(core.module._lfweb_par_num(), 1843750);
  assert.equal(core.module._lfweb_par_den(), 1773447);
  assert.equal(core.module._lfweb_audio_rate(), 48000);
  assert.equal(core.load(await cartridge("input")), OK);
  const samples = core.module._lfweb_advance(0);
  assert.ok(samples >= 0, `advance returned ${samples}`);
  assert.ok(samples <= 962, `samples ${samples}`);
});

test("a play configuration refuses an unsupported image and then loads a good one", async () => {
  const core = await openCore(NTSC_PLAY);
  // A 2 KiB image is a 2600-sized cartridge, which the core refuses.
  assert.equal(core.load(new Uint8Array(2048)), UNSUPPORTED, "2600-sized image");
  assert.equal(core.load(await cartridge("input")), OK);
  core.run(0);
});

const SAVEKEY_PLAY = { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-play-savekey" };

test("the PAL, SaveKey and headerless fixtures load through the play configurations", async () => {
  const pal = await openCore(PAL_PLAY);
  assert.equal(pal.load(await cartridge("palA78")), OK);
  assert.equal(pal.module._lfweb_height(), 292);
  assert.ok(pal.module._lfweb_advance(0) <= 962);

  for (const name of ["saveKey", "saveKeyOnly"]) {
    const core = await openCore(SAVEKEY_PLAY);
    assert.equal(core.load(await cartridge(name)), OK, name);
    core.run(0);
  }

  // The headerless image has no ATARI7800 magic, so the adapter never reads
  // its bytes 57/58 as a header; the explicit NTSC play profile decides.
  const headerless = await openCore(NTSC_PLAY);
  assert.equal(headerless.load(await cartridge("headerlessBin")), OK);
  assert.equal(headerless.module._lfweb_width(), 320);
  assert.equal(headerless.module._lfweb_height(), 242);
  headerless.run(0);
});
