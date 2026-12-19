// SPDX-License-Identifier: Apache-2.0
// A scheduling stand-in, not a core. It implements the _lfweb_* subset the
// producer loop touches so the spike measures scheduling rather than game cost.
// Adapted from tests/web-module/fake-glue/libfuturo-a7800.mjs, with module-local
// state instead of globalThis so it stays importable by the unit test.
export default async function create() {
  const HEAPU8 = new Uint8Array(1 << 17);
  const encoder = new TextEncoder();
  const coreIdPointer = 1024;
  HEAPU8.set(encoder.encode("synthetic\0"), coreIdPointer);
  return {
    HEAPU8,
    UTF8ToString: pointer => {
      let value = "";
      let at = pointer;
      while (HEAPU8[at] !== 0) value += String.fromCharCode(HEAPU8[at++]);
      return value;
    },
    _lfweb_create: () => 0,
    _lfweb_destroy: () => {},
    _lfweb_advance: () => 800,
    _lfweb_audio: () => 4096,
    _lfweb_audio_rate: () => 48000,
    _lfweb_fps_num: () => 39375000,
    _lfweb_fps_den: () => 656711,
    _lfweb_core_id: () => coreIdPointer,
  };
}
