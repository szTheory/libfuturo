#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// End-to-end check of the local Neo Geo (Glueyneo) support in Electron.
//   scripts/build-web-glueyneo.sh          (needs GLUEYNEO_REPOSITORY and Docker)
//   node scripts/check-glueyneo-module.mjs (builds the Star Catch fixture)
//   scripts/prepare-glueyneo-dev.sh
//   node scripts/check-glueyneo-electron.mjs
// Windows appear on screen; leave them focused, or the player pauses. Every run
// has its own temporary profile, and only processes started here are
// terminated. Set GLUEYNEO_CHECK_SHOTS to a directory to keep screenshots and
// GLUEYNEO_CHECK_REPORT to a file to keep the timing numbers.
import { createHash } from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { pathToFileURL } from "node:url";

import { check, focus, root, runCheck, saveStatesOff, text, until, withApp }
  from "./lib/dev-electron.mjs";
import * as protocol from "../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../examples/browser-player/in-process-host.mjs";
import { createPacer } from "../examples/browser-player/pacing.mjs";

const moduleDir = path.join(root, ".local/glueyneo/web");
const fixture = path.join(moduleDir, "fixture/one.gnmv");
const payload = path.join(root, ".local/glueyneo/player");
const nesGame = path.join(root, "build/browser-player/fixtures/input.nes");
const shots = process.env.GLUEYNEO_CHECK_SHOTS;
const DIGEST = "1cc01df8332da743dbab7ee9bd9d1f6bd9ab812cdaa0ad11d3f11d281a1ca4d7";
const REFUSAL = "this local Neo Geo build plays only the unchanged Star Catch test game";
const FPS = 15625 / 264;
const TIMING_RUNS = 3;
const TIMING_MS = 10000;
// Star Catch in 8-pixel tiles: the three lanes, the catcher's row and colours.
const LANES = [9, 19, 29];
const LEFT = 9, CENTER = 19, RIGHT = 29, ROW = 22;
const DIGIT = { 0: "14,17,19,21,25,17,14", 1: "4,12,4,4,4,4,14" };
const report = { fixtureSha256: DIGEST, timing: [] };

// Runs in the page before its scripts. It sets English for the assertions, taps
// whatever is connected to the audio output (after volume and mute), records
// the loudest sample, reads the game's tiles and offers a synthetic controller.
function initScript() {
  try { localStorage.setItem("lf:language", "en"); } catch { /* Opaque origin. */ }
  window.__peak = 0;
  const taps = [];
  const connect = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (target, ...rest) {
    if (target && target === this.context?.destination) {
      const analyser = this.context.createAnalyser();
      analyser.fftSize = 32768;
      connect.call(this, analyser);
      taps.push(analyser);
    }
    return connect.call(this, target, ...rest);
  };
  setInterval(() => {
    for (const analyser of taps) {
      const samples = new Float32Array(analyser.fftSize);
      analyser.getFloatTimeDomainData(samples);
      for (const sample of samples) window.__peak = Math.max(window.__peak, Math.abs(sample));
    }
  }, 100);

  const screen = () => document.querySelector("#screen");
  const pixel = (x, y) => {
    const canvas = screen();
    const scale = canvas.height / 224;
    const data = canvas.getContext("2d")
      .getImageData(Math.floor((x + 0.5) * scale), Math.floor((y + 0.5) * scale), 1, 1).data;
    return data[3] === 255 ? data[0] + "," + data[1] + "," + data[2] : "";
  };
  const tile = (x, y) => pixel(x * 8 + 4, y * 8 + 4);
  window.__tile = tile;
  // The lane (tile column) holding the catcher, cyan or green, or 0.
  window.__catcher = () => [9, 19, 29].find(x => ["0,255,255", "0,255,0"].includes(tile(x, 22))) ?? 0;
  window.__star = () => {
    for (const lane of [9, 19, 29]) {
      for (let row = 6; row <= 20; row += 1) {
        if (tile(lane, row) === "255,255,0") return { lane, row };
      }
    }
    return null;
  };
  // A 5x7 character as seven row masks, to read the score.
  window.__glyph = (column, line) => Array.from({ length: 7 }, (_, y) => {
    let mask = 0;
    for (let x = 1; x <= 5; x += 1) {
      const colour = pixel(column * 8 + x, line * 8 + y);
      if (colour && colour !== "0,0,0") mask |= 1 << (5 - x);
    }
    return mask;
  }).join(",");

  const real = navigator.getGamepads.bind(navigator);
  window.__pad = null; // an array of held button numbers once connected
  navigator.getGamepads = () => window.__pad === null ? real() : [{
    id: "Check Pad (Vendor: 0000 Product: 0000)", index: 0, connected: true, mapping: "standard",
    timestamp: performance.now(), axes: [0, 0, 0, 0],
    buttons: Array.from({ length: 17 }, (_, index) => {
      const pressed = window.__pad.includes(index);
      return { pressed, touched: pressed, value: pressed ? 1 : 0 };
    }),
  }];
}

const session = (appData, run, playerDir = payload) => withApp({
  entry: "scripts/glueyneo-dev-main.cjs", appData, payload: playerDir, initScript,
}, run);

const picture = page => page.evaluate(() => document.querySelector("#screen").toDataURL());
// How many different colours a sparse sample of the picture holds.
const colours = page => page.evaluate(() => {
  const canvas = document.querySelector("#screen");
  const data = canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height).data;
  const seen = new Set();
  for (let at = 0; at < data.length; at += 4 * 7) seen.add((data[at] << 16) | (data[at + 1] << 8) | data[at + 2]);
  return seen.size;
});
// The video predicate: a picture with content that changes within the window.
async function moving(page, ms = 600) {
  if (await colours(page) < 3) return false;
  const first = await picture(page);
  await sleep(ms);
  return first !== await picture(page);
}
// The audio predicate: the loudest output sample over the window.
async function loudest(page, ms) {
  await page.evaluate(() => { window.__peak = 0; });
  await sleep(ms);
  return page.evaluate(() => window.__peak);
}
async function shot(page, name) {
  if (!shots) return;
  fs.mkdirSync(shots, { recursive: true });
  await page.screenshot({ path: path.join(shots, name + ".png") });
}

const loaded = page => page.evaluate(hash => window.__state?.identity?.contentSha256 === hash
  && document.querySelector("#status")?.textContent === "Playing Neo Geo.", DIGEST);

async function open({ app, page, open: openFile }, file) {
  await page.evaluate(() => { document.querySelector("#status").textContent = ""; });
  await focus(app);
  await openFile(file);
}

const atTitle = page => page.evaluate(
  () => window.__catcher() === 0 && window.__star() === null);
const inPage = (page, test, arg, timeout) => page.waitForFunction(test, arg, { timeout, polling: "raf" })
  .then(() => true, () => false);

// A round is running while the catcher is drawn. Start begins one from the
// title and replays one from the result screen.
async function ensureRound(page, start) {
  if (await page.evaluate(() => window.__catcher() !== 0)) return true;
  await start();
  return inPage(page, () => window.__catcher() !== 0 && window.__star() !== null, null, 3000);
}

// One route through the controls: Start, Left and Right move the catcher, and
// the action button catches a star in the gate, which scores.
async function controls(page, label, { start, left, right, holdAction, releaseAction }) {
  const lane = x => inPage(page, expected => window.__catcher() === expected, x, 1500);
  // Begin in a fresh round. Left alone, a running one ends after two misses
  // (about two seconds); one joined halfway could end in the middle of a move.
  await inPage(page, () => window.__catcher() === 0 && window.__star() === null, null, 6000);
  if (!check(`${label}: Start begins a round`, await ensureRound(page, start))) return false;
  let moved = await lane(CENTER);
  const visited = [await page.evaluate(() => window.__catcher())];
  for (const [press, expected] of [[left, LEFT], [right, CENTER], [right, RIGHT], [left, CENTER]]) {
    await press();
    moved = await lane(expected) && moved;
    visited.push(await page.evaluate(() => window.__catcher()));
  }
  check(`${label}: Left and Right move the catcher between the three lanes`, moved,
    `lanes ${visited.join(" ")}`);

  let caught = false;
  for (let attempt = 0; attempt < 8 && !caught; attempt += 1) {
    if (!await ensureRound(page, start)) continue;
    // Take a star early enough to get under it.
    if (!await inPage(page, () => window.__star()?.row <= 10, null, 2500)) continue;
    const { lane: target } = await page.evaluate(() => window.__star());
    for (let step = 0; step < 2; step += 1) {
      const from = await page.evaluate(() => window.__catcher());
      if (!from || from === target) break;
      await (target < from ? left : right)();
      await lane(LANES[LANES.indexOf(from) + Math.sign(target - from)]);
    }
    const score = await page.evaluate(() => window.__glyph(10, 3));
    if (!await inPage(page, x => window.__star()?.lane === x && window.__star().row >= 19, target, 2500)) continue;
    await holdAction();
    caught = await inPage(page, x => window.__tile(x, 22) === "0,255,0", target, 500);
    await releaseAction();
    if (caught) {
      // From 0 the digit must read 1; from any other score it must change.
      check(`${label}: the catch scores`, await inPage(page, ([before, zero, one]) => {
        const now = window.__glyph(10, 3);
        return before === zero ? now === one : now !== before;
      }, [score, DIGIT[0], DIGIT[1]], 2000), await page.evaluate(() => window.__glyph(10, 3)));
    }
  }
  return check(`${label}: the action button catches a star in the gate`, caught);
}

// A tap is held, then left released, for a few frames each, as a hand does it.
// The game acts on a new press only, so two taps of one button need a released
// frame between them.
const TAP_MS = 60;
function keyboard(page) {
  const tap = async key => {
    await page.keyboard.down(key);
    await sleep(TAP_MS);
    await page.keyboard.up(key);
    await sleep(TAP_MS);
  };
  return {
    start: () => tap("Enter"), left: () => tap("ArrowLeft"), right: () => tap("ArrowRight"),
    holdAction: () => page.keyboard.down("KeyZ"),
    releaseAction: () => page.keyboard.up("KeyZ"),
  };
}

// A standard controller: 9 is Start, 14 and 15 the pad, 0 the bottom button.
function controller(page) {
  const hold = buttons => page.evaluate(held => { window.__pad = held; }, buttons);
  const tap = async button => {
    await hold([button]);
    await sleep(TAP_MS);
    await hold([]);
    await sleep(TAP_MS);
  };
  return {
    start: () => tap(9), left: () => tap(14), right: () => tap(15),
    holdAction: () => hold([0]), releaseAction: () => hold([]),
  };
}

// Runs `work` while replaying the game, so stars keep falling and resolving.
async function whilePlaying(page, work) {
  let done = false;
  const replay = (async () => {
    while (!done) {
      await page.keyboard.press("Enter");
      await sleep(400);
    }
  })();
  try {
    return await work();
  } finally {
    done = true;
    await replay;
  }
}

function percentile(sorted, fraction) {
  return sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * fraction))];
}

// The player's own counters over one window: the worker's advance count and
// frame times, and the audio ring's underruns and drops.
async function measure(page) {
  await page.evaluate(() => { window.__rings = []; });
  await whilePlaying(page, () => sleep(TIMING_MS));
  const rings = await page.evaluate(() => window.__rings);
  const first = rings[0];
  const last = rings.at(-1);
  const seconds = (last.pageAt - first.pageAt) / 1000;
  const times = new Map();
  for (const ring of rings) for (const frame of ring.frameTimes) times.set(frame.advances, frame.at);
  const frames = [...times].sort(([a], [b]) => a - b);
  const gaps = frames.slice(1).map(([, at], index) => at - frames[index][1]).sort((a, b) => a - b);
  const fills = rings.map(ring => ring.fill * 1000 / ring.sampleRate);
  const round = value => Math.round(value * 100) / 100;
  return {
    seconds: round(seconds),
    frames: last.advances - first.advances,
    expectedFrames: Math.round(seconds * FPS),
    fps: round((last.advances - first.advances) / seconds),
    underruns: last.underruns - first.underruns,
    drops: last.drops - first.drops,
    failedOrStale: rings.filter(ring => ring.failed || ring.stale).length,
    frameGapMs: {
      p50: round(percentile(gaps, 0.5)), p99: round(percentile(gaps, 0.99)), max: round(gaps.at(-1)),
    },
    // A deadline is missed when the next picture comes over 1.5 frames later.
    lateFrames: gaps.filter(gap => gap > 1500 / FPS).length,
    audioBufferMs: { min: round(Math.min(...fills)), max: round(Math.max(...fills)) },
    loadAverage: round(os.loadavg()[0]),
  };
}

async function playAndCheck(context) {
  const { app, page } = context;
  await open(context, fixture);
  if (!check("the fixture plays", await until(() => loaded(page)), await text(page, "#status"))) return;
  check("the rail names the system",
    (await text(page, "#rail-meta")).includes("Neo Geo"), await text(page, "#rail-meta"));
  check("the title screen is drawn", await until(async () => await colours(page) >= 3 && await atTitle(page)));
  await sleep(1000);
  // Negative controls for both predicates on a real, idle game.
  check("control: the video predicate fails on the still title screen", !await moving(page));
  check("control: the audio predicate reads silence on the title screen", await loudest(page, 1200) === 0);
  await shot(page, "title");

  await page.focus("#screen");
  await controls(page, "keyboard", keyboard(page));
  await shot(page, "playing");
  await whilePlaying(page, async () => {
    check("presented pixels change while playing", await moving(page));
    const peak = await loudest(page, 2500);
    report.outputPeak = Math.round(peak * 1000) / 1000;
    check("the mixed audio is not silent", peak > 0.001, String(peak));

    await page.keyboard.press("m");
    await sleep(1500); // the analyser still holds sound from before the mute
    check("control: the audio predicate fails when muted", await loudest(page, 2500) === 0);
    check("the game keeps running while muted", await moving(page));
    await page.keyboard.press("m");
    check("sound returns after unmuting", await loudest(page, 2500) > 0.001);

    // Present nothing: the game runs on, the screen stays blank.
    await page.evaluate(() => {
      const canvas = document.querySelector("#screen");
      const drawing = canvas.getContext("2d");
      drawing.drawImage = () => {};
      drawing.clearRect(0, 0, canvas.width, canvas.height);
    });
    check("control: the video predicate fails on a blank screen", !await moving(page));
    await page.evaluate(() => { delete document.querySelector("#screen").getContext("2d").drawImage; });
    check("the picture returns", await until(() => moving(page), 3000));
  });

  await page.evaluate(() => { window.__pad = []; });
  await controls(page, "controller", controller(page));
  await page.evaluate(() => { window.__pad = null; });
  await focus(app);
}

async function savesAndGuide(context) {
  const { page } = context;
  check("game saves are off", await text(page, "#save") === "This game doesn't save your progress.",
    await text(page, "#save"));
  await page.evaluate(() => document.querySelector("#quick-menu").click());
  await saveStatesOff(context);
  await page.evaluate(() => document.querySelector("#menu-controls").click());
  const guide = await until(() => page.evaluate(() => [...document.querySelectorAll(
    "#game-controls-map dd")].map(item => item.textContent).join("|")));
  check("controls guide lists Move, A, B, C, D, Coin and Start",
    /^Move\|A\|B\|C\|D\|Coin\|Start\|/.test(guide ?? ""), String(guide));
  check("keyboard help names Coin", (await text(page, "#menu-controls-text")).includes("Right Shift: Coin."));
  await shot(page, "controls");
  await page.evaluate(() => {
    document.querySelector("#menu-controls-back").click();
    document.querySelector("#menu-resume").click();
  });
  check("the game resumes after the menu", await until(() => loaded(page)), await text(page, "#status"));
}

async function exitAndReopen(context) {
  const { page } = context;
  await page.evaluate(() => document.querySelector("#quick-home").click());
  const item = '.recents-item[data-game-system="neogeo"]';
  check("Home parks the game and lists it", await until(() => page.evaluate(selector =>
    document.body.hasAttribute("data-parked")
    && document.querySelector(selector)?.hasAttribute("data-active-game"), item)));
  await shot(page, "home");
  await page.focus(item);
  await page.keyboard.press("x");
  await until(() => page.evaluate(() => Boolean(document.querySelector('dialog[open][data-close-game]'))));
  await page.evaluate(() => document.querySelector('dialog[open][data-close-game] [data-action="confirm"]').click());
  check("Close game leaves the launcher with no game loaded", await until(() => page.evaluate(selector =>
    document.body.dataset.mode === "launcher" && !document.body.hasAttribute("data-parked")
    && Boolean(document.querySelector(selector + ":not([data-active-game])")), item)));
  await page.evaluate(selector => { document.querySelector("#status").textContent = "";
    document.querySelector(selector).click(); }, item);
  check("the closed game reopens from the home screen", await until(() => loaded(page)),
    await text(page, "#status"));
  check("it starts again at the title", await until(() => atTitle(page)));
}

async function relaunch(context) {
  const { app, page } = context;
  const item = '.recents-item[data-game-system="neogeo"]';
  if (!check("after relaunch the home screen lists the game", await until(() => page.evaluate(
    selector => Boolean(document.querySelector(selector)), item)))) return;
  await focus(app);
  await page.evaluate(selector => document.querySelector(selector).click(), item);
  if (!check("it reopens after relaunch", await until(() => loaded(page)), await text(page, "#status"))) return;
  await page.focus("#screen");
  check("Start works after relaunch", await ensureRound(page, keyboard(page).start));

  for (let run = 1; run <= TIMING_RUNS; run += 1) {
    await open(context, fixture);
    if (!check(`timing run ${run}: plays`, await until(() => loaded(page)), await text(page, "#status"))) return;
    await page.focus("#screen");
    await sleep(1000); // past start-up: the audio ring is primed
    const result = await measure(page);
    report.timing.push(result);
    console.log(`INFO timing run ${run}: ${JSON.stringify(result)}`);
    check(`timing run ${run}: paced within 2% of ${FPS.toFixed(3)} frames a second`,
      Math.abs(result.fps - FPS) / FPS < 0.02, String(result.fps));
    check(`timing run ${run}: no audio underrun, drop or stall`,
      result.underruns === 0 && result.drops === 0 && result.failedOrStale === 0,
      `underruns ${result.underruns}, drops ${result.drops}, stale or failed ${result.failedOrStale}`);
  }
}

// Why the player checks identity: the module alone accepts an altered bundle.
async function moduleAcceptsAltered(bytes) {
  const host = createInProcessHost({
    createPacer, protocol, onEvent: () => {},
    loadGlue: async () => (await import(pathToFileURL(
      path.join(moduleDir, "libfuturo-neogeo.mjs")).href)).default(),
  });
  const reply = await host.load(bytes,
    { system: { name: "neogeo", audioRate: 48000, maxBytes: bytes.length } });
  host.close();
  check("control: the module alone loads the altered firmware byte", reply.ok === true,
    JSON.stringify(reply));
}

// A refused file says why, and the player goes on to play something else.
async function refused(context, name, file, reason) {
  const { page } = context;
  await open(context, file);
  const expected = `This cartridge is not supported: ${reason}.`;
  check(`${name} is refused with its reason`,
    await until(async () => await text(page, "#status") === expected), await text(page, "#status"));
  await shot(page, name);
}

async function nesPlays(context, name) {
  await open(context, nesGame);
  check(`${name}: another system still plays`,
    await until(async () => await text(context.page, "#status") === "Playing your NES game."),
    await text(context.page, "#status"));
}

// The same payload with the neogeo module taken out.
function payloadWithoutNeoGeo(temp) {
  const copy = path.join(temp, "bare-payload");
  fs.cpSync(payload, copy, { recursive: true });
  const manifestPath = path.join(copy, "manifest.json");
  const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
  for (const file of manifest.files.filter(entry => entry.role.startsWith("neogeo-"))) {
    fs.rmSync(path.join(copy, file.name));
  }
  manifest.files = manifest.files.filter(entry => !entry.role.startsWith("neogeo-"));
  manifest.cores = manifest.cores.filter(entry => entry.core !== "glueyneo");
  fs.writeFileSync(manifestPath, JSON.stringify(manifest, null, 2) + "\n");
  return copy;
}

async function main() {
  for (const file of [fixture, nesGame, path.join(payload, "manifest.json")]) {
    if (!fs.existsSync(file)) throw new Error(`missing ${path.relative(root, file)}; see the header of this check`);
  }
  const bundle = fs.readFileSync(fixture);
  if (createHash("sha256").update(bundle).digest("hex") !== DIGEST) throw new Error("the fixture differs");
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), "lf-glueyneo-check-"));
  try {
    // One byte in the firmware region's unused padding, half the file, and the
    // manifest version field.
    const write = (name, bytes) => {
      const file = path.join(temp, name + ".gnmv");
      fs.writeFileSync(file, bytes);
      return file;
    };
    const altered = Buffer.from(bundle);
    altered[16 + 12 + 0x4000] ^= 1;
    const version = Buffer.from(bundle);
    version.writeUInt32BE(2, 4);
    await moduleAcceptsAltered(new Uint8Array(altered));

    const appData = path.join(temp, "played");
    await session(appData, async context => {
      await playAndCheck(context);
      await savesAndGuide(context);
      await exitAndReopen(context);
    });
    await session(appData, relaunch);
    await session(path.join(temp, "refusals"), async context => {
      await refused(context, "altered content", write("altered", altered), REFUSAL);
      await refused(context, "truncated content", write("truncated", bundle.subarray(0, bundle.length >> 1)), REFUSAL);
      await refused(context, "another GNMV version", write("version", version), REFUSAL);
      await nesPlays(context, "after refusals");
      await open(context, fixture);
      check("the unchanged fixture still plays after refusals",
        await until(() => loaded(context.page)), await text(context.page, "#status"));
    });
    await session(path.join(temp, "not-installed"), async context => {
      await refused(context, "missing module", fixture, "the Neo Geo core is not installed");
      await nesPlays(context, "without the module");
    }, payloadWithoutNeoGeo(temp));
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
    if (process.env.GLUEYNEO_CHECK_REPORT) {
      fs.writeFileSync(process.env.GLUEYNEO_CHECK_REPORT, JSON.stringify(report, null, 2) + "\n");
    }
  }
}

await runCheck(main, 8);
