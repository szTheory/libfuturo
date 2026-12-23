// SPDX-License-Identifier: Apache-2.0
// Deterministic cartridge fixtures for the story harness. This module is pure:
// the fake core imports it inside a worker (served from /player/fixtures.mjs),
// and the page stories import it through Vite. The cartridge bytes are the only
// knob: the fake core reads the marker after the header, so one fake module
// covers every state without a second manifest.

export const A78_MAGIC = "ATARI7800";
export const NES_MAGIC = "NES\x1A";
export const A78_HEADER_BYTES = 128;
export const NES_HEADER_BYTES = 16;

// The fake core's literal picture. The whole frame is the brand amber; the
// top-left 4x4 block carries the frame count in its red channel so a story can
// prove the picture is still advancing.
export const FRAME_WIDTH = 16;
export const FRAME_HEIGHT = 16;
export const BASE_RGBA = Object.freeze([255, 207, 92, 255]);
export const COUNTER_BLOCK = 4;
export const AUDIO_SAMPLES = 800;
export const FRAMES_BEFORE_HALT = 3;

export const MEDIA_EXTENT = Object.freeze({ a78: 34816, nes: 8192 });
export const MEDIA_IDENTITY = Object.freeze({
  a78: "muhtari-battery-v1",
  nes: "nesturbator-save-ram-v1",
});

export const MODES = Object.freeze(["play", "refuse-load", "fail-after-frames", "slow"]);

const MARKER = "LFMODE:";
const encoder = new TextEncoder();
const decoder = new TextDecoder();

const markerFor = ({ mode, salt, battery }) =>
  `${MARKER}${mode};SALT:${salt};BAT:${battery ? 1 : 0};`;

// Build one cartridge. `mode` is the fake core behaviour, `salt` changes the
// content hash (so stories do not share a save row), and `pal`/`saveKey` set the
// Atari header bytes the page reads before the core is asked anything.
export function makeCartridge({
  system = "a78",
  mode = "play",
  battery = true,
  pal = false,
  saveKey = false,
  salt = 0,
  headerless = false,
} = {}) {
  if (!MODES.includes(mode)) throw new Error(`unknown fixture mode: ${mode}`);
  if (system !== "a78" && system !== "nes") throw new Error(`unknown fixture system: ${system}`);
  const marker = encoder.encode(markerFor({ mode, salt, battery }));
  if (system === "nes") {
    const bytes = new Uint8Array(NES_HEADER_BYTES + marker.length + 64);
    bytes.set([0x4e, 0x45, 0x53, 0x1a], 0);
    bytes[9] = pal ? 1 : 0;
    bytes.set(marker, NES_HEADER_BYTES);
    return bytes;
  }
  const header = headerless ? 0 : A78_HEADER_BYTES;
  const bytes = new Uint8Array(header + marker.length + 64);
  if (!headerless) {
    bytes.set(encoder.encode(A78_MAGIC), 1);
    bytes[57] = pal ? 1 : 0;
    bytes[58] = saveKey ? 0x02 : 0x00;
  }
  bytes.set(marker, header);
  return bytes;
}

// The fake core and the harness read a cartridge the same way. A headerless
// 7800 image has no magic, so the content starts at byte 0.
export function parseCartridge(bytes, system) {
  const magic = system === "nes" ? NES_MAGIC : A78_MAGIC;
  const magicOffset = system === "nes" ? 0 : 1;
  const hasMagic = [...magic].every((letter, at) =>
    bytes[magicOffset + at] === letter.charCodeAt(0));
  const offset = system === "nes"
    ? NES_HEADER_BYTES
    : hasMagic ? A78_HEADER_BYTES : 0;
  const text = decoder.decode(bytes.subarray(offset, offset + 96));
  const mode = new RegExp(`${MARKER}([a-z-]+);`).exec(text)?.[1] ?? "play";
  if (!MODES.includes(mode)) throw new Error(`fake core: unknown mode ${mode}`);
  const salt = Number(new RegExp("SALT:(\\d+);").exec(text)?.[1] ?? 0);
  const battery = (new RegExp("BAT:([01]);").exec(text)?.[1] ?? "1") === "1";
  return { mode, salt, battery };
}

// The battery fixture is deterministic and depends on the salt, so two stories
// never write to the same save key and a reload validates the same bytes.
export function mediaFixture(system, salt = 0) {
  const extent = MEDIA_EXTENT[system];
  if (!extent) throw new Error(`fake core: unknown system ${system}`);
  const bytes = new Uint8Array(extent);
  for (let index = 0; index < extent; index += 1) {
    bytes[index] = (index * 31 + salt * 17) & 0xff;
  }
  return bytes;
}

// The literal frame. `target` is an RGBA view of at least FRAME_WIDTH *
// FRAME_HEIGHT * 4 bytes.
export function writeFramePixels(target, frame) {
  for (let y = 0; y < FRAME_HEIGHT; y += 1) {
    for (let x = 0; x < FRAME_WIDTH; x += 1) {
      const at = (y * FRAME_WIDTH + x) * 4;
      if (x < COUNTER_BLOCK && y < COUNTER_BLOCK) {
        target[at] = frame & 0xff;
        target[at + 1] = 255;
        target[at + 2] = 0;
        target[at + 3] = 255;
        continue;
      }
      target[at] = BASE_RGBA[0];
      target[at + 1] = BASE_RGBA[1];
      target[at + 2] = BASE_RGBA[2];
      target[at + 3] = BASE_RGBA[3];
    }
  }
}

// Signed 16-bit mono samples, one frame's worth. The values are not asserted by
// a story, but they must be a stable shape so the worker's chunking is real.
export function writeAudioSamples(heap16, start, frame, count = AUDIO_SAMPLES) {
  for (let index = 0; index < count; index += 1) {
    heap16[start + index] = ((index * 37 + frame) % 200) - 100;
  }
}
