// SPDX-License-Identifier: Apache-2.0
// Stands in for the built GeoSatchel wasm glue. The save is the real layout:
// "GSSV", version 1, flags, flash length, 16739 console bytes, then the flash,
// which is the cartridge of the loaded "GSPK" package. As in the real bridge,
// the media generation a caller reads is the one seen by the last copy, so it
// does not move until something copies.
const CONSOLE_BYTES = 16739;
const HEADER = 16;

export default async function create() {
  const fake = globalThis.fakeNgpc;
  fake.imports ??= [];
  fake.copies ??= 0;
  const HEAPU8 = new Uint8Array(1 << 20); // room for a 512 KiB package
  const MEDIA_POINTER = 1 << 18;
  const encoder = new TextEncoder();
  let nextString = 32000;
  const writeString = text => {
    const bytes = encoder.encode(`${text}\0`);
    const pointer = nextString;
    HEAPU8.set(bytes, pointer);
    nextString += bytes.length + 8;
    return pointer;
  };
  const strings = {
    core: writeString("geosatchel"),
    version: writeString("0.23.1"),
    build: writeString("libfuturo-test-build"),
    profile: writeString("geosatchel-ngpc-diagnostic-v1"),
    configuration: writeString("ngpc-package-boot"),
    identity: writeString("geosatchel-ngpc-save-v1"),
  };
  const readString = pointer => {
    let value = "";
    let at = pointer;
    while (HEAPU8[at] !== 0) value += String.fromCharCode(HEAPU8[at++]);
    return value;
  };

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
    // The package is larger than the id strings; each gets its own area.
    _malloc: size => (size > 128 ? 1 << 16 : 1024),
    _free: () => {},
    _lfweb_create: () => 0,
    _lfweb_destroy: () => {},
    _lfweb_load: (pointer, size) => {
      // The real module answers any refused package with one status.
      if (fake.loadStatus) return fake.loadStatus;
      const flash = HEAPU8.slice(pointer + HEADER + 65536, pointer + size);
      const media = new Uint8Array(HEADER + CONSOLE_BYTES + flash.length);
      media.set(encoder.encode("GSSV"));
      const view = new DataView(media.buffer);
      view.setUint32(4, 1, true);
      view.setUint32(12, flash.length, true);
      media.set(flash, HEADER + CONSOLE_BYTES);
      fake.media = media;
      fake.generation = 0;
      fake.copied = 0;
      return 0;
    },
    _lfweb_advance: () => 800,
    _lfweb_video: () => 0,
    _lfweb_audio: () => 4096,
    _lfweb_width: () => 160,
    _lfweb_height: () => 152,
    _lfweb_fps_num: () => 6144000,
    _lfweb_fps_den: () => 102485,
    _lfweb_audio_rate: () => 48000,
    _lfweb_par_num: () => 1,
    _lfweb_par_den: () => 1,
    _lfweb_media_copy: () => {
      // A console that cannot be powered off makes the copy slow.
      const until = performance.now() + (fake.copyDelayMs ?? 0);
      while (performance.now() < until);
      fake.copies += 1;
      fake.copied = fake.generation;
      HEAPU8.set(fake.media, MEDIA_POINTER);
      return 0;
    },
    _lfweb_media: () => MEDIA_POINTER,
    _lfweb_media_extent: () => fake.media.length,
    _lfweb_media_generation: () => fake.copied,
    _lfweb_media_identity: () => strings.identity,
    _lfweb_media_import: (pointer, size) => {
      const bytes = HEAPU8.slice(pointer, pointer + size);
      if (size !== fake.media.length) return 1;
      fake.imports.push(bytes);
      fake.media = bytes.slice();
      fake.generation += 1;
      return 0;
    },
    _lfweb_core_id: () => strings.core,
    _lfweb_core_version: () => strings.version,
    _lfweb_build_id: () => strings.build,
    _lfweb_profile_id: () => strings.profile,
    _lfweb_configuration_id: () => strings.configuration,
    _lfweb_api_revision: () => 1,
    _lfweb_behavior_revision: () => 2,
  };
}
