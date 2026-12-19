// SPDX-License-Identifier: Apache-2.0
// Stands in for the built Nesturbator wasm glue in lifecycle tests. Same shape
// as the 7800 fake, with NES geometry, cadence and an 8192-byte save-RAM span.
export default async function create() {
  const fake = globalThis.fakeCore;
  fake.created = (fake.created ?? 0) + 1;
  fake.events ??= [];
  fake.imports ??= [];
  const trap = call => {
    if (fake.trap === call) throw new Error("unreachable");
  };
  const HEAPU8 = new Uint8Array(1 << 17);
  const MEDIA_POINTER = 16384;
  const IDENTITY_POINTER = 30000;
  let nextString = 32000;
  const encoder = new TextEncoder();
  const writeString = text => {
    const bytes = encoder.encode(`${text}\0`);
    const pointer = nextString;
    HEAPU8.set(bytes, pointer);
    nextString += bytes.length + 8;
    return pointer;
  };
  const provenancePointers = {
    _lfweb_core_id: writeString("nesturbator"),
    _lfweb_core_version: writeString("0.1.38"),
    _lfweb_build_id: writeString("libfuturo-test-build"),
    _lfweb_profile_id: writeString("nesturbator-ntsc-v1"),
    _lfweb_configuration_id: writeString("nesturbator-default"),
  };
  HEAPU8.set(encoder.encode("nesturbator-save-ram-v1\0"), IDENTITY_POINTER);

  const readString = pointer => {
    let value = "";
    let at = pointer;
    while (HEAPU8[at] !== 0) value += String.fromCharCode(HEAPU8[at++]);
    return value;
  };
  // Small allocations get distinct offsets so a profile and configuration id
  // cannot alias before _lfweb_create reads them. A larger blob (an imported
  // save) uses one buffer above the string area.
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
    // The player passes no ids for a NES cartridge: the compile-time default
    // is used. The pointers are read only to keep the same shape as the 7800.
    _lfweb_create: (requestedProfile, requestedConfiguration) => {
      fake.profile = requestedProfile ? readString(requestedProfile) : null;
      fake.configuration = requestedConfiguration ? readString(requestedConfiguration) : null;
      return 0;
    },
    _lfweb_destroy: () => { fake.events.push("destroy"); fake.destroyed += 1; },
    _lfweb_load: (pointer, size) => {
      trap("load");
      fake.loads.push(HEAPU8[pointer + size - 1]);
      return 0;
    },
    _lfweb_advance: buttons => {
      trap("advance");
      // The real Nesturbator profile accepts bits 0-15 only; a bit outside its
      // mask is refused and the bridge reports a halted advance (-1).
      if ((buttons & ~0xffff) !== 0) return -1;
      if (fake.halt) return -2;
      fake.events.push("advance");
      fake.frames.push(buttons);
      return 800;
    },
    _lfweb_video: () => 0,
    _lfweb_audio: () => 4096,
    _lfweb_width: () => 256,
    _lfweb_height: () => 240,
    _lfweb_fps_num: () => 39375000,
    _lfweb_fps_den: () => 655171,
    _lfweb_audio_rate: () => 48000,
    _lfweb_par_num: () => 8,
    _lfweb_par_den: () => 7,
    _lfweb_media_copy: () => {
      fake.events.push("media_copy");
      if (!(fake.media instanceof Uint8Array) || fake.media.length !== 8192) return 2;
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
    _lfweb_profile_id: () => provenancePointers._lfweb_profile_id,
    _lfweb_configuration_id: () => provenancePointers._lfweb_configuration_id,
    _lfweb_api_revision: () => 1,
    _lfweb_behavior_revision: () => 26,
  };
}
