// SPDX-License-Identifier: Apache-2.0
// The story-only core. It is an Emscripten-shaped module factory: the worker
// imports it by the manifest's module role and calls its default export with
// `locateFile`. It implements the same _lfweb_* surface the real in-process host
// calls, so the page, the worker, the protocol and the host are all real; only
// the emulator is fake.
//
// Every knob comes from the cartridge bytes (see fixtures.mjs). An unknown
// _lfweb_* route throws instead of returning undefined, so a story that asks for
// a route this fake does not mock fails loudly.
import {
  AUDIO_SAMPLES,
  FRAME_HEIGHT,
  FRAME_WIDTH,
  FRAMES_BEFORE_HALT,
  MEDIA_EXTENT,
  MEDIA_IDENTITY,
  mediaFixture,
  parseCartridge,
  writeAudioSamples,
  writeFramePixels,
} from "./fixtures.mjs";

const HEAP_BYTES = 1 << 20; // 1 MiB: the fixtures are tiny, the heap is not
const VIDEO_POINTER = 4096;
const AUDIO_POINTER = 8192;
const MEDIA_POINTER = 16384; // 34816 bytes of a78 media ends at 51200
const IDENTITY_POINTER = 60000;
const SNAPSHOT_POINTER = 65000; // an 8-byte fake save state
const STRING_POINTER = 70000;
const SCRATCH_POINTER = 800000;
const SCRATCH_END = 900000;
// The fake state format: a four-byte magic and the frame counter. A real core
// has its own format; the storage layer never parses it, so the fake only has
// to round-trip deterministically and refuse anything malformed.
const SNAPSHOT_BYTES = 8;
const SNAPSHOT_MAGIC = [0x4c, 0x46, 0x53, 0x54]; // "LFST"

export default async function create() {
  const HEAPU8 = new Uint8Array(HEAP_BYTES);
  const HEAP16 = new Int16Array(HEAPU8.buffer);
  const encoder = new TextEncoder();

  let nextString = STRING_POINTER;
  const writeString = text => {
    const bytes = encoder.encode(`${text}\0`);
    if (nextString + bytes.length > SCRATCH_POINTER) nextString = STRING_POINTER;
    const pointer = nextString;
    HEAPU8.set(bytes, pointer);
    nextString += bytes.length + 8;
    return pointer;
  };
  const readString = pointer => {
    let value = "";
    let at = pointer;
    while (HEAPU8[at] !== 0) value += String.fromCharCode(HEAPU8[at++]);
    return value;
  };

  let scratch = SCRATCH_POINTER;
  const allocate = size => {
    const bytes = Math.max(1, Number(size) | 0);
    // A fixture larger than the small-allocation window uses the tail region.
    if (bytes > SCRATCH_END - SCRATCH_POINTER) return SCRATCH_END;
    if (scratch + bytes > SCRATCH_END) scratch = SCRATCH_POINTER;
    const pointer = scratch;
    scratch += bytes + 8;
    return pointer;
  };

  const provenance = {
    coreId: writeString("synthetic-fake"),
    version: writeString("0.0.0"),
    build: writeString("storybook-fake"),
  };

  let system = "a78";
  let mode = "play";
  let battery = true;
  let salt = 0;
  let frames = 0;
  let halted = false;
  let generation = 0;
  let profilePointer = 0;
  let configurationPointer = 0;
  let identityPointer = 0;
  let media = mediaFixture("a78", 0);

  const module = {
    HEAPU8,
    HEAP16,
    UTF8ToString: readString,
    lengthBytesUTF8: text => encoder.encode(text).length,
    stringToUTF8(text, pointer, maxBytes) {
      const bytes = encoder.encode(text);
      const length = Math.min(bytes.length, Math.max(0, maxBytes - 1));
      HEAPU8.set(bytes.subarray(0, length), pointer);
      HEAPU8[pointer + length] = 0;
    },
    _malloc: allocate,
    _free: () => {},

    _lfweb_create(requestedProfile, requestedConfiguration) {
      const profile = requestedProfile ? readString(requestedProfile) : "";
      system = profile.startsWith("muhtari") ? "a78" : "nes";
      profilePointer = profile ? writeString(profile) : 0;
      configurationPointer = requestedConfiguration
        ? writeString(readString(requestedConfiguration))
        : 0;
      identityPointer = writeString(MEDIA_IDENTITY[system]);
      media = mediaFixture(system, 0);
      mode = "play";
      battery = true;
      salt = 0;
      frames = 0;
      halted = false;
      generation = 0;
      return 0;
    },

    _lfweb_destroy() {},

    _lfweb_load(pointer, length) {
      const bytes = HEAPU8.subarray(pointer, pointer + length);
      const parsed = parseCartridge(bytes, system);
      mode = parsed.mode;
      battery = parsed.battery;
      salt = parsed.salt;
      frames = 0;
      halted = false;
      generation = 0;
      media = mediaFixture(system, salt);
      // 2 is the bridge's "unsupported cartridge" status.
      return mode === "refuse-load" ? 2 : 0;
    },

    _lfweb_advance() {
      if (halted) return -1;
      frames += 1;
      // The load-time media copy is the save baseline. The first advance moves
      // one byte so the first autosave has something to write; later advances
      // leave it alone, so the autosave settles at "Saved".
      if (frames === 1 && battery) media[0] = 1;
      if (mode === "fail-after-frames" && frames > FRAMES_BEFORE_HALT) {
        halted = true;
        return -1;
      }
      writeFramePixels(
        HEAPU8.subarray(VIDEO_POINTER, VIDEO_POINTER + FRAME_WIDTH * FRAME_HEIGHT * 4),
        frames,
      );
      writeAudioSamples(HEAP16, AUDIO_POINTER / 2, frames, AUDIO_SAMPLES);
      return AUDIO_SAMPLES;
    },

    _lfweb_video: () => VIDEO_POINTER,
    _lfweb_audio: () => AUDIO_POINTER,
    _lfweb_width: () => FRAME_WIDTH,
    _lfweb_height: () => FRAME_HEIGHT,
    _lfweb_fps_num: () => (mode === "slow" ? 10 : 60),
    _lfweb_fps_den: () => 1,
    _lfweb_audio_rate: () => 48000,
    _lfweb_par_num: () => 1,
    _lfweb_par_den: () => 1,

    _lfweb_media_copy() {
      if (!battery) return 2; // unsupported media
      HEAPU8.set(media, MEDIA_POINTER);
      return 0;
    },
    _lfweb_media: () => MEDIA_POINTER,
    _lfweb_media_extent: () => (battery ? MEDIA_EXTENT[system] : 0),
    _lfweb_media_generation: () => generation,
    _lfweb_media_identity: () => (battery ? identityPointer : 0),
    _lfweb_media_import(pointer, length) {
      if (!battery) return 1;
      const extent = MEDIA_EXTENT[system];
      if (length !== extent) return 4;
      for (let index = 0; index < length; index += 1) {
        media[index] = HEAPU8[pointer + index];
      }
      generation += 1;
      return 0;
    },

    // The fake snapshot is the frame counter. Muhtari 0.18.2 reports
    // unsupported in the shipped play configurations, so the fake does too for
    // a78: the catalog shows the same fail-closed behaviour as the real build.
    // Restore never touches media or generation: a save state is not the game's
    // save.
    _lfweb_snapshot_size: () => (system === "a78" ? -2 : SNAPSHOT_BYTES),
    _lfweb_snapshot_capture() {
      HEAPU8.set(SNAPSHOT_MAGIC, SNAPSHOT_POINTER);
      HEAPU8[SNAPSHOT_POINTER + 4] = frames & 0xff;
      HEAPU8[SNAPSHOT_POINTER + 5] = (frames >>> 8) & 0xff;
      HEAPU8[SNAPSHOT_POINTER + 6] = (frames >>> 16) & 0xff;
      HEAPU8[SNAPSHOT_POINTER + 7] = (frames >>> 24) & 0xff;
      return 0;
    },
    _lfweb_snapshot: () => SNAPSHOT_POINTER,
    _lfweb_snapshot_extent: () => SNAPSHOT_BYTES,
    _lfweb_snapshot_restore(pointer, length) {
      if (length !== SNAPSHOT_BYTES) return 1;
      if (SNAPSHOT_MAGIC.some((byte, index) => HEAPU8[pointer + index] !== byte)) {
        return 1;
      }
      frames = HEAPU8[pointer + 4] | (HEAPU8[pointer + 5] << 8)
        | (HEAPU8[pointer + 6] << 16) | (HEAPU8[pointer + 7] << 24);
      return 0;
    },

    _lfweb_core_id: () => provenance.coreId,
    _lfweb_core_version: () => provenance.version,
    _lfweb_build_id: () => provenance.build,
    _lfweb_profile_id: () => profilePointer,
    _lfweb_configuration_id: () => configurationPointer,
    _lfweb_api_revision: () => 8,
    _lfweb_behavior_revision: () => 9,
  };

  return new Proxy(module, {
    get(target, property, receiver) {
      if (typeof property === "string" && property.startsWith("_lfweb_")
          && !(property in target)) {
        throw new Error(`fake core: unmocked route ${property}`);
      }
      return Reflect.get(target, property, receiver);
    },
  });
}
