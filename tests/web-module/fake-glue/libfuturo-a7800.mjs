// SPDX-License-Identifier: Apache-2.0
// Stands in for the built wasm glue in lifecycle tests. The player imports it
// through assetBase; the test watches and steers it through globalThis.fakeCore.
export default async function create() {
  const fake = globalThis.fakeCore;
  fake.created = (fake.created ?? 0) + 1;
  fake.events ??= [];
  fake.imports ??= [];
  // Set fake.trap to "load" or "advance" for a wasm trap in that call.
  const trap = call => {
    if (fake.trap === call) throw new Error("unreachable");
  };
  const HEAPU8 = new Uint8Array(1 << 17);
  const MEDIA_POINTER = 40000;
  const IDENTITY_POINTER = 75000;
  const SNAPSHOT_POINTER = 100000;
  const SNAPSHOT_BYTES = 8;
  const SNAPSHOT_MAGIC = [0x4c, 0x46, 0x53, 0x54]; // "LFST"
  let nextString = 76000;
  const encoder = new TextEncoder();
  const writeString = text => {
    const bytes = encoder.encode(`${text}\0`);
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
  // The runtime create overrides these; a zero pointer keeps the defaults.
  let profilePointer = writeString("muhtari-ntsc-v2");
  let configurationPointer = writeString("muhtari-ntsc-proline");
  const provenancePointers = {
    _lfweb_core_id: writeString("muhtari"),
    _lfweb_core_version: writeString("0.18.2"),
    _lfweb_build_id: writeString("libfuturo-test-build"),
  };
  HEAPU8.set(encoder.encode("muhtari-battery-v1\0"), IDENTITY_POINTER);
  // Small allocations (the two id strings and a cartridge) get distinct
  // offsets so the strings cannot alias before _lfweb_create reads them.
  // Anything larger (an imported save) uses one buffer above the string area.
  let nextSmall = 1024;

  return {
    HEAPU8,
    HEAP16: new Int16Array(HEAPU8.buffer),
    UTF8ToString: readString,
    lengthBytesUTF8: text => encoder.encode(text).length,
    stringToUTF8(text, pointer, maxBytes) {
      const bytes = encoder.encode(text);
      const length = Math.min(bytes.length, Math.max(0, maxBytes - 1));
      HEAPU8.set(bytes.subarray(0, length), pointer);
      HEAPU8[pointer + length] = 0;
    },
    _malloc: size => {
      if (size > 128) return 8192;
      const pointer = nextSmall;
      nextSmall = nextSmall >= 4096 ? 1024 : nextSmall + 128;
      return pointer;
    },
    _free: () => {},
    _lfweb_create: (requestedProfile, requestedConfiguration) => {
      if (requestedProfile) {
        profilePointer = writeString(readString(requestedProfile));
        fake.profile = readString(requestedProfile);
      } else {
        fake.profile = "muhtari-ntsc-v2";
      }
      if (requestedConfiguration) {
        configurationPointer = writeString(readString(requestedConfiguration));
        fake.configuration = readString(requestedConfiguration);
      } else {
        fake.configuration = "muhtari-ntsc-proline";
      }
      return 0;
    },
    _lfweb_destroy: () => { fake.events.push("destroy"); fake.destroyed += 1; },
    _lfweb_load: (pointer, size) => {
      trap("load");
      fake.loads.push(HEAPU8[pointer + size - 1]);
      fake.frameCount = 0;
      return 0;
    },
    _lfweb_advance: buttons => {
      trap("advance");
      if (fake.halt) return -2;
      fake.events.push("advance");
      fake.frames.push(buttons);
      fake.frameCount = (fake.frameCount ?? 0) + 1;
      return 800;
    },
    _lfweb_video: () => 0,
    _lfweb_audio: () => 4096,
    _lfweb_width: () => 4,
    _lfweb_height: () => 2,
    _lfweb_fps_num: () => 39375000,
    _lfweb_fps_den: () => 656711,
    _lfweb_audio_rate: () => 48000,
    _lfweb_par_num: () => 6,
    _lfweb_par_den: () => 7,
    // No battery by default; a test sets fake.media to the 32768-byte
    // SaveKey-only span or the 34816-byte HSC+SaveKey span.
    _lfweb_media_copy: () => {
      fake.events.push("media_copy");
      if (!(fake.media instanceof Uint8Array) ||
          (fake.media.length !== 32768 && fake.media.length !== 34816)) {
        return 2;
      }
      HEAPU8.set(fake.media, MEDIA_POINTER);
      return 0;
    },
    _lfweb_media: () => MEDIA_POINTER,
    _lfweb_media_extent: () => (fake.media instanceof Uint8Array ? fake.media.length : 0),
    _lfweb_media_generation: () => fake.generation ?? 0,
    _lfweb_media_identity: () => IDENTITY_POINTER,
    _lfweb_media_import: (pointer, size) => {
      const bytes = HEAPU8.slice(pointer, pointer + size);
      fake.events.push("media_import");
      fake.imports.push({ size, bytes });
      if (fake.media instanceof Uint8Array && size === fake.media.length) {
        fake.media = Uint8Array.from(bytes);
      }
      return 0;
    },
    _lfweb_core_id: () => provenancePointers._lfweb_core_id,
    _lfweb_core_version: () => provenancePointers._lfweb_core_version,
    _lfweb_build_id: () => provenancePointers._lfweb_build_id,
    _lfweb_profile_id: () => profilePointer,
    _lfweb_configuration_id: () => configurationPointer,
    _lfweb_api_revision: () => 8,
    _lfweb_behavior_revision: () => 9,
    // The fake snapshot is the frame counter; restore never touches media.
    _lfweb_snapshot_size: () => SNAPSHOT_BYTES,
    _lfweb_snapshot_capture: () => {
      const count = fake.frameCount ?? 0;
      HEAPU8.set(SNAPSHOT_MAGIC, SNAPSHOT_POINTER);
      HEAPU8[SNAPSHOT_POINTER + 4] = count & 0xff;
      HEAPU8[SNAPSHOT_POINTER + 5] = (count >>> 8) & 0xff;
      HEAPU8[SNAPSHOT_POINTER + 6] = (count >>> 16) & 0xff;
      HEAPU8[SNAPSHOT_POINTER + 7] = (count >>> 24) & 0xff;
      return 0;
    },
    _lfweb_snapshot: () => SNAPSHOT_POINTER,
    _lfweb_snapshot_extent: () => SNAPSHOT_BYTES,
    _lfweb_snapshot_restore: (pointer, length) => {
      if (length !== SNAPSHOT_BYTES) return 1;
      if (SNAPSHOT_MAGIC.some((byte, index) => HEAPU8[pointer + index] !== byte)) {
        return 1;
      }
      fake.frameCount = HEAPU8[pointer + 4] | (HEAPU8[pointer + 5] << 8)
        | (HEAPU8[pointer + 6] << 16) | (HEAPU8[pointer + 7] << 24);
      return 0;
    },
  };
}
