// SPDX-License-Identifier: Apache-2.0
// Headless check of the local Glueyneo web module through the in-process host.
//   node scripts/check-glueyneo-module.mjs [build output folder]
// Builds the provider's original Star Catch fixture from the exported source
// that scripts/build-web-glueyneo.sh left in that folder. Needs a host C
// compiler (CC, default cc).
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdirSync, readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

import * as protocol from "../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../examples/browser-player/in-process-host.mjs";
import { createPacer } from "../examples/browser-player/pacing.mjs";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const out = resolve(process.argv[2] ?? join(root, ".local/glueyneo/web"));
const source = join(out, "source");
const WIDTH = 320;
const HEIGHT = 224;
const START = 0x02, LEFT = 0x10, RIGHT = 0x20, ACTION = 0x40;
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");
const readJson = path => JSON.parse(readFileSync(join(source, path), "utf8"));

// Full-run digests of the provider's RGB24 and stereo PCM streams for the
// schedules below, recorded from its own Wasm and native runs at
// ac6cbcefee23 (library sources unchanged at the pinned commit).
const EXPECTED = {
  title: {
    video: "b6b22be96ee58b8c5966184d737416d84e082e0842d7cd96f040176411033544",
    pcm: "7b84be2209a6403e23566d8fc79fd9aac11b719fbcaa80fcaaca523f98371c2f",
  },
  win: {
    video: "1613146687b26584ae0647bea5aa3e04676a34e9457830ffa6c3989f71a971ef",
    pcm: "8dc0c9fd81a1ee4062e0e3e9d44389e71372d08d2704754c8866df5f10667364",
  },
  idle: {
    video: "72efc6f98e6f19dc7529f031416d7e6ab08cc665f7fd487bad377f0e92771586",
    pcm: "cf2fd457293814934b6660096e3ed914a52f6ec1db73be9d86771ecfb5ec5a08",
  },
  wrong: {
    video: "c07df934ab92276362110bc8f32b774c3dc05c4a8b308ed7d8ef2b60f222636a",
    pcm: "cf2fd457293814934b6660096e3ed914a52f6ec1db73be9d86771ecfb5ec5a08",
  },
  held: {
    video: "b4b14f21587fd998b5792fcc28e7b8454c936ca28b18a99b612bda0607a8d40b",
    pcm: "15208afc833fbd1ee1f8a005b87783e651594dc4bf77c5e4627a5f697f869ee8",
  },
  boundary: {
    video: "dd36fc7db41a2085f3e1b3353c2631f33e4af2908c5b37d35226554305a005d5",
    pcm: "87e4109dba8c83b310260e82a9ad54638dd73a843cd7e1b4a6df2db478fc0b37",
  },
};

function buildFixture() {
  const directory = join(out, "fixture");
  mkdirSync(directory, { recursive: true });
  const builder = join(directory, "game-builder");
  const homebrew = join(source, "tools/homebrew");
  execFileSync(process.env.CC ?? "cc", [
    "-std=c17", "-Wall", "-Wextra", "-Werror", "-DGN_HOMEBREW_GAME",
    "-I", join(source, "include"), join(homebrew, "build.c"), join(homebrew, "game.c"),
    "-o", builder,
  ], { stdio: "inherit" });
  const bundles = ["one.gnmv", "two.gnmv"].map(name => {
    execFileSync(builder, [join(directory, name)]);
    return new Uint8Array(readFileSync(join(directory, name)));
  });
  const lock = readJson("tools/homebrew/game-lock.json");
  assert.equal(bundles[0].length, lock.bytes, "fixture size");
  assert.equal(sha256(bundles[0]), lock.sha256, "fixture digest");
  assert.equal(sha256(bundles[1]), lock.sha256, "fixture rebuild");
  return bundles[0];
}

// The provider's own input schedules (tools/homebrew/game_check.py).
function script(length, events) {
  const buttons = new Uint8Array(length);
  for (const [frame, mask] of Object.entries(events)) buttons[frame] = mask;
  return buttons;
}
function scenarios() {
  const held = script(130, { 0: START, 1: LEFT, 65: RIGHT });
  held.fill(ACTION, 52);
  held[65] |= RIGHT;
  return {
    title: script(5, {}),
    win: script(190, {
      0: START, 1: LEFT, 2: LEFT, 3: LEFT, 52: ACTION, 53: ACTION, 65: RIGHT,
      112: ACTION, 125: RIGHT, 172: ACTION, 186: START,
    }),
    idle: script(130, { 0: START, 126: START }),
    wrong: script(130, { 0: START, 52: ACTION, 69: RIGHT, 112: ACTION }),
    held,
    boundary: script(123, { 0: START, 1: LEFT, 60: RIGHT, 121: START }),
  };
}

const events = [];
const host = createInProcessHost({
  createPacer,
  protocol,
  loadGlue: async () => {
    const url = pathToFileURL(join(out, "libfuturo-neogeo.mjs"));
    return (await import(url)).default();
  },
  onEvent: event => events.push(
    event.type === "frame" ? { ...event, pixels: event.pixels.slice() } : event),
});
const system = { name: "neogeo", audioRate: 48000, maxBytes: 2 * 1024 * 1024 };
const load = bytes => host.load(bytes, { system });
let now = 0;

// stop() resets the pacer, so every tick is exactly one guest frame.
function run(buttons) {
  const frames = [];
  for (const mask of buttons) {
    events.length = 0;
    host.stop();
    host.tick({ nowMs: (now += 17), buttons: mask, audio: true });
    const video = events.find(event => event.type === "frame");
    const audio = events.find(event => event.type === "audio");
    assert.ok(video && audio, `no frame or audio: ${events.map(e => e.type)}`);
    assert.equal(events.some(e => e.type === "stopped" || e.type === "media"), false);
    const rgb = new Uint8Array(WIDTH * HEIGHT * 3);
    for (let i = 0; i < WIDTH * HEIGHT; i += 1) {
      rgb.set(video.pixels.subarray(i * 4, i * 4 + 3), i * 3);
    }
    frames.push({ rgb, mono: audio.samples });
  }
  return frames;
}

// The bridge averages stereo to mono. Repeating each value restores the
// provider's stream only if both channels were equal, which holds for this game.
function digests(frames) {
  const video = createHash("sha256");
  const pcm = createHash("sha256");
  for (const { rgb, mono } of frames) {
    video.update(rgb);
    const stereo = new Int16Array(mono.length * 2);
    mono.forEach((value, i) => stereo.fill(value, 2 * i, 2 * i + 2));
    pcm.update(new Uint8Array(stereo.buffer));
  }
  return { video: video.digest("hex"), pcm: pcm.digest("hex") };
}

const bundle = buildFixture();

const first = await load(bundle);
assert.equal(first.ok, true, JSON.stringify(first));
assert.deepEqual(first.geometry, { width: WIDTH, height: HEIGHT, parNum: 0, parDen: 0 });
assert.deepEqual(first.fps, { num: 15625, den: 264 });
assert.equal(first.provenance.profileId, "glueyneo-mvs-v1");
assert.equal(first.provenance.configurationId, "glueyneo-mvs-v1-rgb24");
assert.equal(first.media.code, "unsupported", "persistence must stay disabled");
assert.equal(host.captureSnapshot().code, "unsupported", "save states must stay disabled");
console.log("load ok", JSON.stringify(first.provenance));

const results = {};
for (const [name, buttons] of Object.entries(scenarios())) {
  assert.equal((await load(bundle)).ok, true, `reload for ${name}`);
  const frames = run(buttons);
  const got = digests(frames);
  const peak = Math.max(...frames.map(f => f.mono.reduce((m, v) => Math.max(m, Math.abs(v)), 0)));
  assert.equal(got.video, EXPECTED[name].video, `${name} video`);
  assert.equal(got.pcm, EXPECTED[name].pcm, `${name} audio`);
  assert.equal((await load(bundle)).ok, true);
  assert.deepEqual(digests(run(buttons)), got, `${name} repeat run differs`);
  results[name] = { frames, got, peak };
  console.log(`${name}: ${frames.length} frames, peak ${peak}, video ${got.video.slice(0, 12)}, ` +
    `pcm ${got.pcm.slice(0, 12)} match the provider's digests, repeat identical`);
}

// Input reaches the guest: same frame count, different inputs, different picture.
assert.notEqual(results.idle.got.video, results.wrong.got.video);
assert.notEqual(results.idle.got.video, results.held.got.video);
const differs = results.idle.frames.findIndex(
  (f, i) => sha256(f.rgb) !== sha256(results.wrong.frames[i].rgb));
assert.ok(differs >= 52, "pictures must not diverge before the inputs do");
assert.ok(results.win.peak > 100, "audio is silent");
assert.equal(results.title.peak, 0, "title should be silent");
console.log(`input changes frames (idle vs wrong diverge at frame ${differs}); audio non-silent`);

const altered = (offset, value) => {
  const copy = bundle.slice();
  copy[offset] = value;
  return copy;
};
const refused = {
  empty: new Uint8Array(0),
  "header only": bundle.slice(0, 16),
  "one byte short": bundle.slice(0, -1),
  "half": bundle.slice(0, bundle.length >> 1),
  "trailing byte": Uint8Array.from([...bundle, 0]),
  "bad magic": altered(0, 0x58),
  "bad version": altered(7, 9),
  "bad region count": altered(15, 7),
  "bad region role": altered(19, 9),
};
for (const [name, bytes] of Object.entries(refused)) {
  const reply = await load(bytes);
  assert.equal(reply.ok, false, `${name} was accepted`);
  console.log(`refused ${name}: ${reply.code} (status ${reply.status})`);
}
const oversized = await host.load(bundle, { system: { ...system, maxBytes: bundle.length - 1 } });
assert.equal(oversized.code, "limit");
assert.equal((await load(bundle)).ok, true, "a good load after refusals");
assert.equal(digests(run(scenarios().win)).video, results.win.got.video);
host.close();
console.log("glueyneo module check passed");
