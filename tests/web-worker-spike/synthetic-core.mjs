// SPDX-License-Identifier: Apache-2.0
// A scheduling stand-in, not a core. It implements the full _lfweb_* surface the
// shipped in-process host calls, so the Phase 24 shipped-module gate can drive
// the real worker, worklet, protocol, pacer and host with a pure-JS core. The
// constants are modelled on tests/web-module/fake-glue/libfuturo-a7800.mjs
// (Apache-2.0); state is module-local so the core runs inside a worker and never
// reads globalThis.
export default async function create() {
  const HEAPU8 = new Uint8Array(1 << 17);
  const encoder = new TextEncoder();
  // The identity span the host copies when the core has media; this stand-in
  // reports no battery (media_copy returns 2), so the span is never read.
  const MEDIA_POINTER = 40000;
  const IDENTITY_POINTER = 75000;
  HEAPU8.set(encoder.encode("synthetic-media-v1\0"), IDENTITY_POINTER);
  // Strings live above the small-allocation area; allocations never alias them.
  let nextString = 76000;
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
  // The host writes the profile and configuration strings, then frees them; the
  // core copies them into its own string area so the id getters stay valid.
  let profilePointer = writeString("synthetic-ntsc-v1");
  let configurationPointer = writeString("synthetic-play");
  const provenancePointers = {
    _lfweb_core_id: writeString("synthetic"),
    _lfweb_core_version: writeString("0.0.0"),
    _lfweb_build_id: writeString("synthetic-gate"),
  };
  // Small allocations (the two id strings and a cartridge) get distinct offsets
  // so the strings cannot alias before _lfweb_create reads them. Anything larger
  // uses one buffer above the small area.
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
      if (requestedProfile) profilePointer = writeString(readString(requestedProfile));
      if (requestedConfiguration) {
        configurationPointer = writeString(readString(requestedConfiguration));
      }
      return 0;
    },
    _lfweb_destroy: () => {},
    _lfweb_load: () => 0,
    _lfweb_advance: () => 800,
    _lfweb_video: () => 0,
    _lfweb_audio: () => 4096,
    _lfweb_width: () => 4,
    _lfweb_height: () => 2,
    _lfweb_fps_num: () => 39375000,
    _lfweb_fps_den: () => 656711,
    _lfweb_audio_rate: () => 48000,
    _lfweb_par_num: () => 6,
    _lfweb_par_den: () => 7,
    // No battery: 2 is the host's "unsupported media" status.
    _lfweb_media_copy: () => 2,
    _lfweb_media: () => MEDIA_POINTER,
    _lfweb_media_extent: () => 0,
    _lfweb_media_generation: () => 0,
    _lfweb_media_identity: () => IDENTITY_POINTER,
    _lfweb_media_import: () => 0,
    _lfweb_core_id: () => provenancePointers._lfweb_core_id,
    _lfweb_core_version: () => provenancePointers._lfweb_core_version,
    _lfweb_build_id: () => provenancePointers._lfweb_build_id,
    _lfweb_profile_id: () => profilePointer,
    _lfweb_configuration_id: () => configurationPointer,
    _lfweb_api_revision: () => 8,
    _lfweb_behavior_revision: () => 9,
  };
}
