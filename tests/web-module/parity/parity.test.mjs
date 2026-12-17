// SPDX-License-Identifier: Apache-2.0
// The built wasm player must produce the same picture and sound bytes as a
// native build of the same sources. Run scripts/play-web.sh --build-only first.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { existsSync } from "node:fs";
import { readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import { buildFixtures, ROOT } from "../fixtures.mjs";

const COMMIT = "9a16023de2c5445653d877c4af3ca4ed051c451b";
const FRAMES = 120;
const BUTTON_1 = 1 << 0;
const BUTTON_2 = 1 << 1;
const UP = 1 << 4;
const DOWN = 1 << 5;
const LEFT = 1 << 6;
const RIGHT = 1 << 7;
const RESET = 1 << 16;
const SELECT = 1 << 17;

// Ten frames per step, repeating.
const STEPS = [0, BUTTON_1, BUTTON_2, UP, DOWN, LEFT, RIGHT, UP | BUTTON_1,
  RESET, SELECT, BUTTON_1 | BUTTON_2, 0];
const script = Array.from({ length: FRAMES }, (_, frame) => STEPS[Math.floor(frame / 10) % STEPS.length]);

const source = join(ROOT, "build/browser-player/lib/_deps/muhtari-src");
const glue = join(ROOT, "build/browser-player/dist/libfuturo-a7800.mjs");
const work = join(ROOT, "build/browser-player/parity");

for (const name of ["input", "twoButton"]) {
test(`wasm picture and PCM match the native build for every frame (${name})`, async () => {
  assert.ok(existsSync(glue), "run scripts/play-web.sh --build-only first");
  const head = execFileSync("git", ["-C", source, "rev-parse", "HEAD"]).toString().trim();
  assert.equal(head, COMMIT, "the fetched core is not Muhtari 0.18.2");

  const fixtures = buildFixtures();
  const run = (command, args) => execFileSync(command, args, { stdio: ["ignore", "pipe", "inherit"] });
  run("cmake", [
    "-S", join(ROOT, "tests/web-module/parity"), "-B", work, "-DCMAKE_BUILD_TYPE=Release",
    `-DMUHTARI_SOURCE_DIR=${source}`, `-DMUHTARI_COMMIT=${COMMIT}`,
  ]);
  run("cmake", ["--build", work, "--parallel", "--target", "dump"]);

  const words = Buffer.alloc(FRAMES * 4);
  script.forEach((buttons, frame) => words.writeUInt32LE(buttons, frame * 4));
  await writeFile(join(work, "script.bin"), words);
  run(join(work, "dump"), [fixtures[name], join(work, "script.bin"), join(work, "native.bin")]);
  const native = await readFile(join(work, "native.bin"));

  const { default: create } = await import(pathToFileURL(glue).href);
  const core = await create();
  assert.equal(core._lfweb_create(), 0);
  const content = await readFile(fixtures[name]);
  const pointer = core._malloc(content.length);
  core.HEAPU8.set(content, pointer);
  assert.equal(core._lfweb_load(pointer, content.length), 0);
  core._free(pointer);

  const pictureBytes = core._lfweb_width() * core._lfweb_height() * 4;
  const pictures = new Set();
  let audible = false;
  let at = 0;
  for (let frame = 0; frame < FRAMES; frame += 1) {
    const count = core._lfweb_advance(script[frame]);
    assert.ok(count >= 0, `frame ${frame}: advance returned ${count}`);

    const picture = native.subarray(at, at += pictureBytes);
    const video = core._lfweb_video();
    assert.ok(picture.equals(core.HEAPU8.subarray(video, video + pictureBytes)),
      `frame ${frame}: picture differs`);

    assert.equal(count, native.readUInt32LE(at), `frame ${frame}: sample count differs`);
    at += 4;
    const pcm = native.subarray(at, at += count * 2);
    const audio = core._lfweb_audio();
    assert.ok(pcm.equals(core.HEAPU8.subarray(audio, audio + count * 2)),
      `frame ${frame}: PCM differs`);

    audible ||= pcm.some(byte => byte !== 0);
    pictures.add(picture.toString("base64"));
  }
  assert.equal(at, native.length, "the native dump holds more frames than were compared");
  // The two button cartridge plays no tone.
  assert.equal(audible, name === "input", "unexpected silence or sound");
  assert.ok(pictures.size > 1, "the native dump never changes its picture");
  core._lfweb_destroy();
});
}
