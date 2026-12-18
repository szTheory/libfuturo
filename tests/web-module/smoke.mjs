// SPDX-License-Identifier: Apache-2.0
// End to end: run the one command as a person would (the opener is a stub), then
// drive the served page in Chrome. Run scripts and Chrome belong to this process.
//   node tests/web-module/smoke.mjs                     headless, every check
//   node tests/web-module/smoke.mjs --headed --measure  OPENS A CHROME WINDOW for
//                                   a 30 s speed and underrun measurement
//   node tests/web-module/smoke.mjs --measure           the same code without a
//                                   window; it does not count as the measurement
import assert from "node:assert/strict";
import { execFileSync, spawn } from "node:child_process";
import { chmod, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { delimiter, join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";

import { launchChrome, waitFor } from "./cdp.mjs";
import { buildFixtures, ROOT } from "./fixtures.mjs";

const flags = process.argv.slice(2);
if (flags.some(flag => flag !== "--headed" && flag !== "--measure")
    || (flags.includes("--headed") && !flags.includes("--measure"))) {
  console.error("Usage: node tests/web-module/smoke.mjs [[--headed] --measure]");
  process.exit(2);
}
const headed = flags.includes("--headed");
const measuring = flags.includes("--measure");

// Watches the audio path and the status line from outside, and stands in for the
// controller list. The player module has no test hook.
const OBSERVE = `(() => {
  const seen = window.__audio = {
    contexts: [], gains: [], pushes: 0, samples: 0, report: null, reports: [] };
  window.AudioContext = class extends window.AudioContext {
    constructor(...args) { super(...args); seen.contexts.push(this); seen.options = args[0]; }
    createGain() { const gain = super.createGain(); seen.gains.push(gain); return gain; }
  };
  window.AudioWorkletNode = class extends window.AudioWorkletNode {
    constructor(...args) {
      super(...args);
      const post = this.port.postMessage.bind(this.port);
      this.port.postMessage = (message, transfer) => {
        if (message.push) { seen.pushes += 1; seen.samples += message.push.length; }
        post(message, transfer);
      };
      this.port.addEventListener("message", ({ data }) => {
        seen.report = data;
        seen.reports.push({ at: performance.now(), ...data });
      });
      this.port.start();
    }
  };
  window.__pads = [];
  navigator.getGamepads = () => window.__pads;
  window.__states = [];
  document.addEventListener("DOMContentLoaded", () => {
    const status = document.querySelector("#status");
    new MutationObserver(() => window.__states.push(status.textContent))
      .observe(status, { childList: true });
  });
})()`;

// A stand-in core whose picture differs at every pixel, so that any resampling
// shows. The fixture cartridges draw one flat colour, which would hide it.
const PATTERN_CORE = `export default async () => {
  const HEAPU8 = new Uint8Array(1 << 20);
  for (let y = 0; y < 242; y += 1) {
    for (let x = 0; x < 320; x += 1) {
      const on = (x + y) % 2 ? 255 : 0;
      HEAPU8.set([on, x % 3 ? 255 - on : (x * 5 + y) & 255, y % 2 ? 40 : 200, 255], (y * 320 + x) * 4);
    }
  }
  return {
    HEAPU8, HEAP16: new Int16Array(HEAPU8.buffer),
    _malloc: () => 400000, _free() {}, _lfweb_create: () => 0, _lfweb_destroy() {},
    _lfweb_load: () => 0, _lfweb_advance: () => 800, _lfweb_video: () => 0,
    _lfweb_audio: () => 500000, _lfweb_width: () => 320, _lfweb_height: () => 242,
    _lfweb_fps_num: () => 60, _lfweb_fps_den: () => 1, _lfweb_audio_rate: () => 48000,
    _lfweb_par_num: () => 6, _lfweb_par_den: () => 7,
  };
};`;

const results = [];
async function check(name, run) {
  try {
    const note = await run();
    results.push("pass");
    console.log(`pass     ${name}${note ? ` (${note})` : ""}`);
  } catch (error) {
    results.push("fail");
    console.log(`FAIL     ${name}: ${error.message}`);
  }
}
function notRun(name, why) {
  results.push("not run");
  console.log(`not run  ${name}: ${why}`);
}

const fixtures = buildFixtures();
const scratch = await mkdtemp(join(tmpdir(), "libfuturo-smoke-"));
const record = join(scratch, "arguments");
let server = null;
const browsers = [];

// A page in its own Chrome, with the player loaded and errors collected.
async function openPlayer(url,
  { autoplay = true, patternCore = false, window = false, ratio, size = "1280,900" } = {}) {
  const chrome = await launchChrome([
    `--window-size=${size}`,
    // A real device scale factor. DevTools emulation is no substitute: under it
    // Chrome lays out in CSS pixels and reports the box in them.
    ...(ratio ? [`--force-device-scale-factor=${ratio}`] : []),
    ...(autoplay ? ["--autoplay-policy=no-user-gesture-required"] : []),
  ], { headed: window });
  browsers.push(chrome);
  const { page } = chrome;
  const errors = [];
  page.onEvent((method, params) => {
    if (method === "Runtime.exceptionThrown") errors.push(params.exceptionDetails.text);
    if (method === "Runtime.consoleAPICalled" && ["error", "assert"].includes(params.type)) {
      errors.push(params.args.map(arg => arg.value ?? arg.description).join(" "));
    }
    if (method === "Log.entryAdded" && params.entry.level === "error") {
      errors.push(`${params.entry.text} ${params.entry.url ?? ""}`);
    }
    if (method === "Fetch.requestPaused") {
      page.send("Fetch.fulfillRequest", {
        requestId: params.requestId,
        responseCode: 200,
        responseHeaders: [{ name: "Content-Type", value: "text/javascript" }],
        body: Buffer.from(PATTERN_CORE).toString("base64"),
      }).catch(error => errors.push(error.message));
    }
  });
  await page.send("Runtime.enable");
  await page.send("Log.enable");
  await page.send("Page.enable");
  await page.send("Page.bringToFront"); // headless fullscreen needs a focused page
  if (patternCore) {
    await page.send("Fetch.enable", { patterns: [{ urlPattern: "*/libfuturo-a7800.mjs" }] });
  }
  await page.send("Page.addScriptToEvaluateOnNewDocument", { source: OBSERVE });
  await page.send("Page.navigate", { url });
  await waitFor(() => page.evaluate(
    "document.readyState === 'complete' && !!document.querySelector('#file')"), "the page");

  const text = selector => page.evaluate(`document.querySelector("${selector}").textContent`);
  const status = () => text("#status");
  const choose = async file => {
    const { root } = await page.send("DOM.getDocument");
    const { nodeId } = await page.send("DOM.querySelector", { nodeId: root.nodeId, selector: "#file" });
    await page.send("DOM.setFileInputFiles", { nodeId, files: [file] });
  };
  const says = wanted => waitFor(async () => await status() === wanted, `status "${wanted}"`)
    .catch(async error => { throw new Error(`${error.message}; it says "${await status()}"`); });
  const play = async (file, name) => {
    await choose(file);
    await says(`Playing ${name}.`);
  };
  // A real pointer click, which counts as a user gesture.
  const click = async selector => {
    const { x, y } = await page.evaluate(`(() => {
      const button = document.querySelector("${selector}");
      button.scrollIntoView({ block: "nearest" });
      const rect = button.getBoundingClientRect();
      return { x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 };
    })()`);
    for (const type of ["mousePressed", "mouseReleased"]) {
      await page.send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
    }
  };
  const key = (type, code, keyCode) => page.send("Input.dispatchKeyEvent",
    { type, code, key: code, windowsVirtualKeyCode: keyCode });
  const frames = () => page.evaluate(
    "new Promise(done => requestAnimationFrame(() => requestAnimationFrame(() => done(true))))");
  return { page, errors, status, says, choose, play, click, key, frames, text, close: chrome.close };
}

// Everything measured about the picture as laid out now.
const GEOMETRY = `(() => {
  const canvas = document.querySelector("#screen");
  const rect = canvas.getBoundingClientRect();
  const box = canvas.parentElement.getBoundingClientRect();
  const ratio = devicePixelRatio;
  return {
    ratio, width: canvas.width, height: canvas.height,
    left: rect.left * ratio, top: rect.top * ratio,
    shownWidth: rect.width * ratio, shownHeight: rect.height * ratio,
    boxWidth: box.width * ratio, boxHeight: box.height * ratio,
  };
})()`;

// Compares the canvas with what the player should have drawn for the pattern.
const DRAWN = sharp => `(async () => {
  const { layout, columnTable, resampleColumns } = await import("/libfuturo-player.mjs");
  const core = await (await import("/libfuturo-a7800.mjs")).default();
  const canvas = document.querySelector("#screen");
  const N = canvas.height / 242;
  const wide = new Uint8Array(canvas.width * 242 * 4);
  resampleColumns(core.HEAPU8.slice(0, 320 * 242 * 4), 320, 242, columnTable(320, canvas.width), wide);
  const { data } = canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height);
  let wrong = 0;
  for (let y = 0; y < canvas.height; y += 1) {
    const row = Math.floor(y / N) * canvas.width * 4;
    for (let at = 0; at < canvas.width * 4; at += 1) {
      if (data[y * canvas.width * 4 + at] !== wide[row + at]) wrong += 1;
    }
  }
  return wrong;
})()`;

// Compares a screenshot of the viewport with the canvas's own pixels.
const SHOWN = png => `(async () => {
  const bytes = Uint8Array.from(atob("${png}"), letter => letter.charCodeAt(0));
  const shot = await createImageBitmap(new Blob([bytes], { type: "image/png" }),
    { colorSpaceConversion: "none", premultiplyAlpha: "none" });
  const canvas = document.querySelector("#screen");
  const rect = canvas.getBoundingClientRect();
  const left = Math.round(rect.left * devicePixelRatio);
  const top = Math.round(rect.top * devicePixelRatio);
  const copy = new OffscreenCanvas(canvas.width, canvas.height).getContext("2d");
  copy.drawImage(shot, -left, -top);
  const seen = copy.getImageData(0, 0, canvas.width, canvas.height).data;
  const drawn = canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height).data;
  // Only the part inside the window can be in the screenshot.
  const acrossEnd = Math.min(canvas.width, shot.width - left);
  const downEnd = Math.min(canvas.height, shot.height - top);
  let wrong = 0;
  let compared = 0;
  for (let y = Math.max(0, -top); y < downEnd; y += 1) {
    for (let x = Math.max(0, -left); x < acrossEnd; x += 1) {
      const at = (y * canvas.width + x) * 4;
      compared += 1;
      if (seen[at] !== drawn[at] || seen[at + 1] !== drawn[at + 1] || seen[at + 2] !== drawn[at + 2]) wrong += 1;
    }
  }
  return { wrong, compared, total: canvas.width * canvas.height };
})()`;

async function checkPicture(player, sharp, { whole = true } = {}) {
  const { page } = player;
  await player.frames();
  const at = await page.evaluate(GEOMETRY);
  const near = (value, wanted, what) =>
    assert.ok(Math.abs(value - wanted) < 0.01, `${what} is ${value}, not ${wanted}`);
  const N = at.height / 242;
  assert.ok(Number.isInteger(N), `height ${at.height} is not a whole multiple of 242`);
  const perPixel = sharp ? 320 : 320 * 6 / 7;
  assert.equal(at.width, Math.round(perPixel * N), "width");
  const largest = Math.max(1, Math.floor(Math.min(
    Math.floor(at.boxHeight + 0.01) / 242, Math.floor(at.boxWidth + 0.01) / perPixel)));
  assert.equal(N, largest, `N=${N} in a ${at.boxWidth}x${at.boxHeight} box`);
  near(at.shownWidth, at.width, "displayed width");
  near(at.shownHeight, at.height, "displayed height");
  near(at.left, Math.round(at.left), "left edge");
  near(at.top, Math.round(at.top), "top edge");
  assert.equal(await page.evaluate(DRAWN(sharp)), 0, "drawn bytes differ from the expected picture");
  const { data } = await page.send("Page.captureScreenshot", { format: "png" });
  const shown = await page.evaluate(SHOWN(data));
  assert.ok(shown.compared > 0 && (!whole || shown.compared === shown.total),
    `only ${shown.compared} of ${shown.total} pixels were on screen`);
  assert.equal(shown.wrong, 0, `${shown.wrong} of ${shown.compared} screen pixels differ from the canvas`);
  return `${at.width}x${at.height}, N=${N}, ${shown.compared} screen pixels equal`;
}

// The patterned picture, loaded and paused so that the frame is stable.
async function openPicture(url, options) {
  const player = await openPlayer(url, { patternCore: true, ...options });
  const file = join(scratch, "pattern.a78");
  await writeFile(file, Buffer.from("\0ATARI7800"));
  await player.play(file, "pattern.a78");
  await player.click("#pause");
  await player.says("Paused. Select Resume to continue.");
  return player;
}

async function pictureChecks(url) {
  for (const ratio of [1, 1.25, 1.5, 2]) {
    const player = await openPicture(url, { ratio });
    const { page } = player;
    for (const sharp of [false, true]) {
      const mode = `${sharp ? "Sharp pixels" : "TV shape"} at ratio ${ratio}`;
      if (sharp) await player.click("#sharp");
      await check(`picture, window, ${mode}`, async () => {
        assert.equal(await page.evaluate("devicePixelRatio"), ratio);
        return checkPicture(player, sharp);
      });
      await player.click("#fullscreen");
      const full = await waitFor(() => page.evaluate("!!document.fullscreenElement"),
        "fullscreen", 3000).catch(() => false);
      if (!full) {
        notRun(`picture, fullscreen, ${mode}`, "this Chrome did not enter fullscreen");
        continue;
      }
      await delay(300);
      await check(`picture, fullscreen, ${mode}`, () => checkPicture(player, sharp));
      await page.evaluate("document.exitFullscreen().then(() => true)");
      await delay(300);
    }
    await check(`picture page at ratio ${ratio} has no console errors`,
      () => assert.deepEqual(player.errors, []));
    await player.close();
  }

  // A change of ratio and box without a reload; the sizes here are emulated, so
  // only the redraw is checked.
  const small = await openPicture(url, { ratio: 1.25, size: "500,420" });
  await check("a window too small for the picture keeps 1x and scrolls", async () => {
    const at = await small.page.evaluate(GEOMETRY);
    assert.ok(at.height >= 242 && at.height % 242 === 0, `height ${at.height}`);
    assert.ok(await small.page.evaluate("document.documentElement.scrollHeight > innerHeight"), "no scroll");
    await small.page.evaluate("scrollTo(7, document.documentElement.scrollHeight), true");
    return checkPicture(small, false, { whole: false });
  });
  await small.close();
}

async function pageChecks(url) {
  const player = await openPlayer(url);
  const { page } = player;
  const disabled = () => page.evaluate(
    "['pause', 'reset', 'mute'].map(id => document.getElementById(id).disabled)");
  // One source pixel from the middle of the picture, as a string.
  const colour = () => page.evaluate(`(() => {
    const canvas = document.querySelector("#screen");
    return String(canvas.getContext("2d").getImageData(canvas.width >> 1, canvas.height >> 1, 1, 1).data);
  })()`);
  const changes = (from, what) => waitFor(async () => await colour() !== from, what, 3000);
  const returns = (to, what) => waitFor(async () => await colour() === to, what, 3000);

  await check("empty state", async () => {
    assert.equal(await player.status(), "No game loaded. Choose a .nes or .a78 file to play.");
    assert.deepEqual(await disabled(), [true, true, true]);
    assert.equal(await page.evaluate(
      "getComputedStyle(document.querySelector('#screen')).visibility"), "hidden");
  });

  await check("a chosen file loads and plays with sound", async () => {
    await player.play(fixtures.input, "input.a78");
    assert.ok((await page.evaluate("__states")).includes("Loading game..."), "no loading line");
    assert.deepEqual(await disabled(), [false, false, false]);
    await waitFor(async () => (await colour()) !== "0,0,0,255", "a picture");
    await waitFor(() => page.evaluate("__audio.contexts[0]?.state === 'running'"), "running audio");
    await waitFor(() => page.evaluate("__audio.report?.received > 24000"), "PCM in the worklet");
    assert.equal(await page.evaluate("document.activeElement.id"), "screen");
  });

  await check("no underruns or drops for 10 s after warm-up", async () => {
    await delay(2000);
    const before = await page.evaluate("__audio.report");
    await delay(10000);
    const after = await page.evaluate("__audio.report");
    assert.ok(after.received - before.received > 9 * 48000, "the game did not keep running");
    assert.equal(after.underruns - before.underruns, 0, "underruns");
    assert.equal(after.drops - before.drops, 0, "drops");
    return `underruns ${after.underruns}, drops ${after.drops} in total`;
  });

  await check("an arrow key changes the picture while held", async () => {
    const idle = await colour();
    await player.key("rawKeyDown", "ArrowUp", 38);
    await changes(idle, "the held key");
    await player.key("keyUp", "ArrowUp", 38);
    await returns(idle, "the release");
  });

  await check("Tab moves focus off the canvas", async () => {
    await player.key("rawKeyDown", "Tab", 9);
    await player.key("keyUp", "Tab", 9);
    assert.notEqual(await page.evaluate("document.activeElement.id"), "screen");
  });

  await check("controller Button 2 acts and is released when unplugged", async () => {
    await player.play(fixtures.twoButton, "two-button.a78");
    await delay(200);
    const idle = await colour();
    await page.evaluate(`window.__pads = [{ mapping: "standard", connected: true, axes: [0, 0],
      buttons: Array.from({ length: 17 }, (_, index) => ({ pressed: index === 1 })) }], true`);
    await changes(idle, "the controller");
    await page.evaluate("window.__pads = [], true");
    await returns(idle, "the unplug");
  });

  for (const [name, leave, back] of [
    ["window blur", "window.dispatchEvent(new Event('blur'))", "window.dispatchEvent(new Event('focus'))"],
    ["hidden tab",
      `Object.defineProperty(document, 'visibilityState', { configurable: true, get: () => 'hidden' });
       document.dispatchEvent(new Event('visibilitychange'))`,
      `delete document.visibilityState; document.dispatchEvent(new Event('visibilitychange'))`],
  ]) {
    await check(`${name} (simulated) suspends, then resumes by itself without a burst`, async () => {
      await page.evaluate(`${leave}, true`);
      await player.says("Paused while you are away.");
      const stopped = await page.evaluate("__audio.samples");
      await delay(1500);
      assert.equal(await page.evaluate("__audio.samples"), stopped, "sound while away");
      const pushed = await page.evaluate(`(async () => {
        const from = __audio.samples;
        const started = performance.now();
        ${back};
        await new Promise(done => setTimeout(done, 500));
        return { samples: __audio.samples - from, seconds: (performance.now() - started) / 1000 };
      })()`);
      await player.says("Playing two-button.a78.");
      const limit = (pushed.seconds + 0.1) * 48000;
      assert.ok(pushed.samples > 0 && pushed.samples < limit,
        `${pushed.samples} samples in ${pushed.seconds} s`);
    });
  }

  await check("Pause, Resume and Mute", async () => {
    await player.click("#pause");
    await player.says("Paused. Select Resume to continue.");
    assert.equal(await player.text("#pause"), "Resume");
    await player.click("#pause");
    await player.says("Playing two-button.a78.");
    await player.click("#mute");
    assert.equal(await player.text("#mute"), "Unmute");
    assert.equal(await page.evaluate("__audio.gains[0].gain.value"), 0);
    await player.click("#mute");
    assert.equal(await page.evaluate("__audio.gains[0].gain.value"), 1);
    assert.equal(await page.evaluate("document.activeElement.id"), "screen");
  });

  const pal = Buffer.from(await readFile(fixtures.input));
  pal[57] |= 1;
  const rejected = [
    ["a PAL file", "pal.a78", pal,
      "This cartridge is not supported: PAL cartridges are not supported. Choose another .nes or .a78 file."],
    ["an unreadable file", "noise.a78", Buffer.alloc(4096, 7),
      "This file is not a game that can be loaded. Choose another .nes or .a78 file."],
    ["an oversize file", "huge.a78", Buffer.alloc(1048705),
      "This cartridge is not supported: the file is too large. Choose another .nes or .a78 file."],
    ["an oversize NES file", "huge.nes", Buffer.alloc(64 * 1024 * 1024 + 1),
      "This cartridge is not supported: the file is too large. Choose another .nes or .a78 file."],
  ];
  for (const [what, name, bytes, copy] of rejected) {
    await check(`${what} gives its reason, then a good file plays`, async () => {
      const file = join(scratch, name);
      await writeFile(file, bytes);
      await player.choose(file);
      await player.says(copy);
      assert.equal(await page.evaluate("document.querySelector('#status').getAttribute('role')"), "alert");
      assert.deepEqual(await disabled(), [true, true, true]);
      await player.play(fixtures.input, "input.a78");
      assert.equal(await page.evaluate("document.querySelector('#status').getAttribute('role')"), "status");
    });
  }

  await check("a long file name wraps without horizontal scroll", async () => {
    const name = `${"long_name_".repeat(20)}.a78`;
    const file = join(scratch, name);
    await writeFile(file, await readFile(fixtures.input));
    await page.send("Emulation.setDeviceMetricsOverride",
      { width: 480, height: 700, deviceScaleFactor: 1, mobile: false });
    await player.play(file, name);
    assert.ok(await page.evaluate("document.documentElement.scrollWidth <= innerWidth"), "scrolls sideways");
    await page.send("Emulation.clearDeviceMetricsOverride");
  });

  // NES: both PAL header shapes, an unsupported mapper and a playable control
  // fixture, then the 7800 still works in the same page.
  const refuse = async (fixture, file, copy) => {
    const path = join(scratch, file);
    await writeFile(path, await readFile(fixtures[fixture]));
    await player.choose(path);
    await player.says(copy);
    assert.equal(await page.evaluate("document.querySelector('#status').getAttribute('role')"), "alert");
    assert.deepEqual(await disabled(), [true, true, true]);
  };
  const palNesCopy = "This cartridge is not supported: PAL cartridges are not supported. Choose another .nes or .a78 file.";

  await check("a PAL iNES 1 NES file gives its reason",
    () => refuse("pal", "pal.nes", palNesCopy));
  await check("a PAL NES 2.0 file gives its reason",
    () => refuse("palNes2", "pal-nes2.nes", palNesCopy));
  await check("an unsupported NES mapper gives its reason",
    () => refuse("unsupported", "unsupported.nes",
      "This cartridge is not supported: this cartridge type is not supported. Choose another .nes or .a78 file."));

  await check("a NES cartridge plays with picture, sound, controls and no Reset", async () => {
    await player.play(fixtures.nesInput, "input.nes");
    await waitFor(async () => (await colour()) !== "0,0,0,255", "a NES picture");
    // The first non-black frame can still be the PPU's reset backdrop; let the
    // cartridge's own palette settle before taking the idle picture.
    await delay(300);
    assert.equal(await page.evaluate("document.getElementById('reset').hidden"), true);
    assert.equal(await page.evaluate("document.title"), "LibFuturo NES Player");
    await waitFor(() => page.evaluate("__audio.report?.received > 0"), "NES PCM in the worklet");
    const idle = await colour();
    await player.key("rawKeyDown", "ArrowUp", 38);
    await changes(idle, "the held NES key");
    await player.key("keyUp", "ArrowUp", 38);
    await returns(idle, "the NES release");
  });

  await check("a .a78 load still works after a NES game", async () => {
    await player.play(fixtures.input, "input.a78");
    assert.equal(await page.evaluate("document.title"), "LibFuturo Atari 7800 Player");
    assert.equal(await page.evaluate("document.getElementById('reset').hidden"), false);
    await waitFor(async () => (await colour()) !== "0,0,0,255", "the 7800 picture");
  });

  await check("no console errors", () => assert.deepEqual(player.errors, []));
  if (process.env.SMOKE_SCREENSHOT) {
    await player.play(fixtures.input, "input.a78");
    await delay(300);
    const { data } = await page.send("Page.captureScreenshot", { format: "png" });
    await writeFile(process.env.SMOKE_SCREENSHOT, Buffer.from(data, "base64"));
  }
  await player.close();
}

async function blockedSoundCheck(url) {
  const player = await openPlayer(url, { autoplay: false });
  await player.choose(fixtures.input);
  await check("blocked sound: the game runs and Turn on sound starts it", async () => {
    // Blocked sound is reported up to 250 ms after "Playing", so wait for it.
    await waitFor(async () => await player.status() === "Playing without sound. Select Turn on sound.",
      "the blocked-sound status", 5000);
    await player.click("#sound");
    await player.says("Playing input.a78.");
    assert.ok(await player.page.evaluate("document.querySelector('#sound').hidden"));
    await waitFor(() => player.page.evaluate("__audio.report?.received > 0"), "PCM");
  });
  await player.close();
}

// One run of 30 s: the display's refresh rate, emulated time against wall time
// (samples at 48 kHz between worklet reports), and underruns after warm-up.
async function measure(url) {
  const player = await openPlayer(url, { window: headed });
  const { page } = player;
  await player.play(fixtures.input, "input.a78");
  await player.click("#mute"); // the fixture plays a constant tone; keep it silent
  await delay(3000);
  const run = await page.evaluate(`(async () => {
    const intervals = [];
    const states = window.__states.length;
    const first = __audio.reports.length;
    let last;
    let done = false;
    const tick = now => {
      if (last !== undefined) intervals.push(now - last);
      last = now;
      if (!done) requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
    await new Promise(finish => setTimeout(finish, 30500));
    done = true;
    intervals.sort((a, b) => a - b);
    const reports = __audio.reports.slice(first);
    return {
      refresh: 1000 / intervals[intervals.length >> 1], intervals: intervals.length,
      start: reports[0], end: reports.at(-1), interrupted: window.__states.slice(states),
      fills: reports.map(report => report.fill).sort((a, b) => a - b),
      baseLatency: __audio.contexts[0].baseLatency, outputLatency: __audio.contexts[0].outputLatency,
    };
  })()`);
  const seconds = (run.end.at - run.start.at) / 1000;
  const speed = (run.end.received - run.start.received) / 48000 / seconds;
  const underruns = run.end.underruns - run.start.underruns;
  const drops = run.end.drops - run.start.drops;
  console.log(`measured ${seconds.toFixed(1)} s ${headed ? "in a visible window" : "HEADLESS (does not count)"}: `
    + `display ${run.refresh.toFixed(3)} Hz (${run.intervals} refreshes), speed ${speed.toFixed(5)}, `
    + `underruns ${underruns}, drops ${drops} after warm-up`);
  const medianFill = run.fills[run.fills.length >> 1] / 48;
  console.log(`ring fill median ${medianFill.toFixed(1)} ms, min ${(run.fills[0] / 48).toFixed(1)} ms, `
    + `max ${(run.fills.at(-1) / 48).toFixed(1)} ms; baseLatency ${run.baseLatency} s, `
    + `outputLatency ${run.outputLatency} s (browser-reported, not relied on)`);
  await check("speed within 0.5% and no underruns", () => {
    assert.deepEqual(run.interrupted, [], "the game was interrupted; run again without touching the window");
    assert.ok(seconds >= 29, `only ${seconds} s of reports`);
    assert.ok(Math.abs(speed - 1) <= 0.005, `speed ${speed}`);
    assert.equal(underruns, 0, "underruns");
  });
  await check("no console errors", () => assert.deepEqual(player.errors, []));
  await player.close();
}

try {
  const stub = join(scratch, "open");
  await writeFile(stub, `#!/bin/sh\nprintf '%s\\n' "$@" > '${record}'\n`);
  await chmod(stub, 0o755);
  const env = { ...process.env, PATH: `${scratch}${delimiter}${process.env.PATH}` };
  const resolved = execFileSync("/bin/sh", ["-c", "command -v open"], { env }).toString().trim();
  if (resolved !== stub) throw new Error("the opener stub is not first on PATH; not launching");

  server = spawn(join(ROOT, "scripts/play-web.sh"), [], {
    env, stdio: ["ignore", "pipe", "inherit"],
  });
  let output = "";
  server.stdout.on("data", chunk => { output += chunk; });
  const url = await waitFor(() => {
    if (server.exitCode !== null) throw new Error(`play-web.sh exited:\n${output}`);
    return /Player server listening at (http:\/\/127\.0\.0\.1:\d+)\n/.exec(output)?.[1];
  }, "the server address", 600000);
  await check("one command builds, serves and calls the opener", async () => {
    const opened = await waitFor(async () => {
      const text = await readFile(record, "utf8").catch(() => "");
      return text.endsWith("\n") && text;
    }, "the opener");
    assert.equal(opened, `-a\nGoogle Chrome\n${url}\n`);
  });

  if (measuring) {
    await measure(url);
  } else {
    await pageChecks(url);
    await blockedSoundCheck(url);
    await pictureChecks(url);
    notRun("speed on a visible display", "run with --headed --measure; it opens a window");
    notRun("physical controller", "needs a person");
  }
} finally {
  for (const chrome of browsers) await chrome.close().catch(() => {});
  if (server && server.exitCode === null && server.signalCode === null) {
    const exited = new Promise(done => server.once("exit", done));
    server.kill("SIGTERM");
    await exited;
  }
  await rm(scratch, { recursive: true, force: true });
}

const count = wanted => results.filter(result => result === wanted).length;
console.log(`smoke: ${count("fail") ? "FAIL" : "pass"} (${count("pass")} passed, `
  + `${count("fail")} failed, ${count("not run")} not run)`);
process.exitCode = count("fail") ? 1 : 0;
