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
  let nextString = 76000;
  const encoder = new TextEncoder();
  const writeString = text => {
    const bytes = encoder.encode(`${text}\0`);
    const pointer = nextString;
    HEAPU8.set(bytes, pointer);
    nextString += bytes.length + 8;
    return pointer;
  };
  const provenancePointers = {
    _lfweb_core_id: writeString("muhtari"),
    _lfweb_core_version: writeString("0.18.2"),
    _lfweb_build_id: writeString("libfuturo-test-build"),
    _lfweb_profile_id: writeString("muhtari-ntsc-v2"),
    _lfweb_configuration_id: writeString("muhtari-ntsc-proline"),
  };
  HEAPU8.set(encoder.encode("muhtari-battery-v1\0"), IDENTITY_POINTER);

  return {
    HEAPU8,
    HEAP16: new Int16Array(HEAPU8.buffer),
    UTF8ToString(pointer) {
      let value = "";
      let at = pointer;
      while (HEAPU8[at] !== 0) value += String.fromCharCode(HEAPU8[at++]);
      return value;
    },
    _malloc: () => 1024,
    _free: () => {},
    _lfweb_create: () => 0,
    _lfweb_destroy: () => { fake.events.push("destroy"); fake.destroyed += 1; },
    _lfweb_load: (pointer, size) => {
      trap("load");
      fake.loads.push(HEAPU8[pointer + size - 1]);
      return 0;
    },
    _lfweb_advance: buttons => {
      trap("advance");
      if (fake.halt) return -2;
      fake.events.push("advance");
      fake.frames.push(buttons);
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
    // No battery by default; a test sets fake.media to the 34816-byte span.
    _lfweb_media_copy: () => {
      fake.events.push("media_copy");
      if (!(fake.media instanceof Uint8Array) || fake.media.length !== 34816) return 2;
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
    _lfweb_api_revision: () => 8,
    _lfweb_behavior_revision: () => 9,
  };
}
