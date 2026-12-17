// SPDX-License-Identifier: Apache-2.0
// Stands in for the built wasm glue in lifecycle tests. The player imports it
// through assetBase; the test watches and steers it through globalThis.fakeCore.
export default async function create() {
  const fake = globalThis.fakeCore;
  fake.created = (fake.created ?? 0) + 1;
  // Set fake.trap to "load" or "advance" for a wasm trap in that call.
  const trap = call => {
    if (fake.trap === call) throw new Error("unreachable");
  };
  const HEAPU8 = new Uint8Array(1 << 16);
  return {
    HEAPU8,
    HEAP16: new Int16Array(HEAPU8.buffer),
    _malloc: () => 1024,
    _free: () => {},
    _lfweb_create: () => 0,
    _lfweb_destroy: () => { fake.destroyed += 1; },
    _lfweb_load: (pointer, size) => {
      trap("load");
      fake.loads.push(HEAPU8[pointer + size - 1]);
      return 0;
    },
    _lfweb_advance: buttons => {
      trap("advance");
      if (fake.halt) return -2;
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
  };
}
