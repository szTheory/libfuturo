// SPDX-License-Identifier: Apache-2.0
// Headless check of the published DuoSpool HuCard web provider, driven through
// `scripts/fp run` with the release's own authored test cards.
//   node scripts/check-duospool-module.mjs [work folder]
// Downloads the pinned release archive into the work folder when it is absent,
// checks its SHA-256 and extracts it into an empty folder. The archive is
// downloaded code, so `fp run` executes it under Node's permission model with
// an empty environment: it reads this repository's scripts, player and the work
// folder, writes only the output folder, and gets no network or subprocesses.
// Needs a host `unzip`.
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { inflateSync } from "node:zlib";

const VERSION = "v1.24-preview.2";
const SOURCE = "19beeed9e7dda6fa48be9b0bbf682ccf59c95b4d";
const ARCHIVE = `duospool-futuroplayer-${VERSION}.zip`;
const ARCHIVE_SHA256 = "710c7489a7868dd405f2e64824926b9cf1b014fa713d1c5d469461cab32439ea";
const PROFILE = "duospool-pce-hucard-2btn-v1";
// The one bit of the pad port that tells the consoles apart, as the card reads it.
const CONSOLES = [
  { name: "turbografx-16", config: "duospool-hucard-default", region: 0 },
  { name: "pc-engine", config: "duospool-hucard-pc-engine", region: 1 },
];
const BUTTONS = ["I", "II", "Select", "Run", "Up", "Right", "Down", "Left"];

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const work = resolve(process.argv[2] ?? join(root, ".local/duospool"));
const archive = join(work, "dl", ARCHIVE);
const pkg = join(work, "check/pkg");
const scratch = join(work, "check/out");
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

async function unpack() {
  if (!existsSync(archive)) {
    const url = `https://github.com/szTheory/duospool/releases/download/${VERSION}/${ARCHIVE}`;
    const response = await fetch(url, { signal: AbortSignal.timeout(60_000) });
    assert.ok(response.ok, `download failed: ${response.status}`);
    mkdirSync(dirname(archive), { recursive: true });
    writeFileSync(archive, Buffer.from(await response.arrayBuffer()));
  }
  assert.equal(sha256(readFileSync(archive)), ARCHIVE_SHA256, "release archive digest");
  rmSync(join(work, "check"), { recursive: true, force: true });
  mkdirSync(pkg, { recursive: true });
  mkdirSync(scratch, { recursive: true });
  execFileSync("unzip", ["-q", archive, "-d", pkg], { timeout: 30_000 });
}

function fpRun(args, exit = 0) {
  const child = spawnSync(process.execPath, [
    "--permission",
    ...["scripts", "examples"].map(folder => `--allow-fs-read=${join(root, folder)}`),
    `--allow-fs-read=${work}`,
    `--allow-fs-write=${scratch}`,
    join(root, "scripts/fp"), "run", "--module", join(pkg, "pce-module.mjs"), ...args,
  ], { encoding: "utf8", env: {}, timeout: 120_000, maxBuffer: 16 * 1024 * 1024 });
  assert.equal(child.status, exit,
    `fp run ${args.join(" ")}: exit ${child.status} ${child.signal ?? ""}\n${child.stderr}${child.stdout}`);
  return JSON.parse(child.stdout);
}

const load = (config, content, ...extra) =>
  fpRun(["--content", content, "--profile", PROFILE, "--config", config, ...extra]);
const refused = (config, content, pattern, ...extra) => {
  const report = fpRun(
    ["--content", content, "--profile", PROFILE, "--config", config, ...extra], 3);
  assert.equal(report.result, "refused");
  assert.match(report.error, pattern);
};

// fp run writes 8-bit RGBA PNGs with filter 0 on every row. The card paints the
// whole picture one colour: a 9-bit console palette word, read back from RGB.
function word(path) {
  const png = readFileSync(path);
  const data = [];
  let width = 0, height = 0;
  for (let at = 8; at < png.length; at += 12 + png.readUInt32BE(at)) {
    const type = png.toString("latin1", at + 4, at + 8);
    const body = png.subarray(at + 8, at + 8 + png.readUInt32BE(at));
    if (type === "IHDR") [width, height] = [body.readUInt32BE(0), body.readUInt32BE(4)];
    if (type === "IDAT") data.push(body);
  }
  const raw = inflateSync(Buffer.concat(data));
  const colour = at => raw.toString("hex", at, at + 3);
  for (let y = 0; y < height; y += 1) {
    assert.equal(raw[y * (width * 4 + 1)], 0, "PNG filter");
    for (let x = 0; x < width; x += 1) {
      assert.equal(colour(y * (width * 4 + 1) + 1 + x * 4), colour(1), `${path} is not one colour`);
    }
  }
  const [red, green, blue] = [1, 2, 3].map(at => Math.round(raw[at] * 7 / 255));
  return (green << 6) | (red << 3) | blue;
}

// Neutral, then each button and two together, four frames held and four released.
function schedule() {
  const presses = [...BUTTONS.map((name, i) => ({ name, bits: 1 << i, cue: 3 + i })),
    { name: "I+II", bits: 3, cue: 11 }];
  const input = [];
  const expected = [{ name: "neutral", frame: 19, cue: 1 }];
  presses.forEach((press, i) => {
    const start = 20 + i * 8;
    input.push(`${start}-${start + 3} ${press.bits}`);
    expected.push({ name: press.name, frame: start + 3, cue: press.cue },
      { name: `${press.name} released`, frame: start + 7, cue: 2 });
  });
  const path = join(scratch, "input.txt");
  writeFileSync(path, input.join("\n") + "\n");
  return { path, expected, frames: 20 + presses.length * 8 };
}

function checkConsole(console_, journey) {
  const card = join(pkg, "controls.pce");
  const shots = join(scratch, console_.name);
  const wav = join(scratch, `${console_.name}.wav`);
  const common = ["--frames", `${journey.frames}`, "--input", journey.path];
  const report = load(console_.config, card, ...common, "--repeat", "3",
    "--screenshot", journey.expected.map(entry => entry.frame).join(","), "--out", shots, "--wav", wav);
  assert.deepEqual(
    [report.core.coreId, report.core.coreVersion, report.core.profileId, report.core.configurationId],
    ["duospool", VERSION, PROFILE, console_.config]);
  assert.equal(report.core.buildId, `duospool-libfuturo-${VERSION}+${SOURCE.slice(0, 12)}`);
  assert.deepEqual([report.geometry.width, report.geometry.height], [256, 240]);
  assert.deepEqual(report.fps, { num: 59826, den: 1000 });
  assert.equal(report.audioRate, 48000);
  assert.equal(report.state.status, "unsupported");
  assert.equal(report.battery.status, "unsupported");
  assert.equal(report.determinism.status, "pass");
  // Mono at 48 kHz: 802 or 803 samples a frame. Twice that would be stereo.
  assert.ok(Math.abs(report.audio.samples - journey.frames * 48000 / 59.826) < 2, "sample count");
  assert.equal(report.audio.silent, false);
  for (const { name, frame, cue } of journey.expected) {
    assert.equal(word(join(shots, `frame-${frame}.png`)), console_.region * 256 + cue,
      `${console_.name}: ${name}`);
  }
  const baseline = join(scratch, `${console_.name}.json`);
  writeFileSync(baseline, JSON.stringify(report));
  assert.deepEqual(load(console_.config, card, ...common, "--expect", baseline).expect.mismatches, []);
  const idle = load(console_.config, card, "--frames", `${journey.frames}`);
  assert.notEqual(idle.video.hash, report.video.hash, "input must change the picture");
  console.log(`${console_.name} controls: ${journey.expected.length} pictures match the card's ` +
    `codes for ${BUTTONS.length} buttons and I+II; ${journey.frames} frames, ` +
    `${report.audio.samples} samples, peak ${report.audio.peak}, 3 repeats and a second process identical`);

  const second = load(console_.config, join(pkg, "consumer-io.pce"), "--frames", "300", "--repeat", "3");
  assert.equal(second.determinism.status, "pass");
  console.log(`${console_.name} consumer-io: 300 frames, 3 repeats identical, ` +
    `peak ${second.audio.peak}, ${second.audio.silent ? "silent" : "audible"}`);
  return report;
}

function checkRefusals() {
  const config = CONSOLES[0].config;
  const card = readFileSync(join(pkg, "controls.pce"));
  const sized = bytes => {
    const path = join(scratch, `size-${bytes}.pce`);
    const image = Buffer.alloc(bytes);
    card.copy(image, 0, 0, Math.min(bytes, card.length));
    writeFileSync(path, image);
    return path;
  };
  const K = 1024;
  const accepted = [128, 384, 512, 768, 1024];
  for (const size of accepted) load(config, sized(size * K), "--frames", "30", "--no-state");
  console.log(`accepted ${accepted.join(", ")} KiB padded copies of the card`);
  refused(config, sized(0), /content file is empty/);
  const bad = [1, 64 * K, 256 * K - 1, 256 * K + 512, 320 * K, 1024 * K + 1, 2048 * K];
  for (const size of bad) refused(config, sized(size), /refused the content/);
  refused("duospool-hucard-other", join(pkg, "controls.pce"), /refused its profile and configuration/);
  const save = sized(8 * K);
  refused(config, join(pkg, "controls.pce"), /battery save was refused/, "--save-in", save);
  console.log(`refused empty, ${bad.length} wrong sizes, an unknown console and a battery save`);
}

await unpack();
const journey = schedule();
const [first, second] = CONSOLES.map(entry => checkConsole(entry, journey));
assert.notEqual(first.video.hash, second.video.hash, "the two consoles must differ");
checkRefusals();
console.log("duospool module check passed");
