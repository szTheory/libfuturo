// SPDX-License-Identifier: Apache-2.0
// End to end: run the one command as a person would (the opener is a stub), then
// drive the served page in Chrome. Run scripts and Chrome belong to this process.
//   node tests/web-module/smoke.mjs                     headless, every check
//   node tests/web-module/smoke.mjs --measure [--headed]
//                                   a 30 s speed and underrun measurement;
//                                   --headed opens a Chrome window, and either
//                                   flag implies measuring on its own
//   node tests/web-module/smoke.mjs --measure           the same code without a
//                                   window; it does not count as the measurement
//   ... --json PATH                 also write the measurement summary as JSON;
//                                   requires --measure or --headed
import assert from "node:assert/strict";
import { execFileSync, spawn } from "node:child_process";
import { chmod, cp, mkdir, mkdtemp, readFile, readdir, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { delimiter, join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";

import { sha256Hex } from "../../examples/browser-player/saves.mjs";
import { copyDigested } from "../../examples/browser-player/make-manifest.mjs";
import { createStaticServer } from "../../examples/browser-player/serve.mjs";
import { launchChrome, waitFor } from "./cdp.mjs";
import { buildFixtures, ROOT } from "./fixtures.mjs";
import { parseArgs, summarize, writeSummary } from "./measure-summary.mjs";
import { analyzeProbe, buildProbe, runProbe } from "../web-worker-spike/key-picture.mjs";
import { compareKeyPicture } from "../web-worker-spike/spike-helpers.mjs";

let options;
try {
  options = parseArgs(process.argv.slice(2));
} catch (error) {
  console.error(error.message
    + "\nUsage: node tests/web-module/smoke.mjs [--measure [--headed]] [--json PATH]"
    + " (--headed implies --measure)");
  process.exit(2);
}
const { headed, measuring, jsonPath } = options;

// Watches the audio context and the status line from outside, and stands in for
// the controller list. The worklet's node port is transferred to the worker, so
// the ring counters are read from the page's `__ring`/`__rings` state mirror,
// never from that port. The player module has no test hook.
const OBSERVE = `(() => {
  const seen = window.__audio = { contexts: [], gains: [] };
  window.__ring = null;
  window.__rings = [];
  window.AudioContext = class extends window.AudioContext {
    constructor(...args) { super(...args); seen.contexts.push(this); seen.options = args[0]; }
    createGain() { const gain = super.createGain(); seen.gains.push(gain); return gain; }
  };
  window.__pads = [];
  navigator.getGamepads = () => window.__pads;
  window.__states = [];
  window.__saves = [];
  window.__idb = { opens: [] };
  const idbOpen = indexedDB.open.bind(indexedDB);
  indexedDB.open = (name, version) => {
    window.__idb.opens.push(name);
    return idbOpen(name, version);
  };
  document.addEventListener("DOMContentLoaded", () => {
    const status = document.querySelector("#status");
    const controls = ["pause", "reset", "mute", "sharp", "fullscreen",
      "select", "left-difficulty", "right-difficulty", "region", "savekey"];
    new MutationObserver(() => {
      window.__states.push(status.textContent);
      // The whole console group is disabled while a game loads.
      if (status.textContent === "Loading game...") {
        window.__loadingDisabled = controls.map(id => document.getElementById(id).disabled);
      }
    }).observe(status, { childList: true });
    const save = document.querySelector("#save");
    new MutationObserver(() => window.__saves.push(save.textContent))
      .observe(save, { childList: true });
  });
})()`;

// A stand-in core whose picture differs at every pixel, so that any resampling
// shows. The fixture cartridges draw one flat colour, which would hide it.
const PATTERN_CORE = `export default async () => {
  const HEAPU8 = new Uint8Array(1 << 20);
  const encoder = new TextEncoder();
  for (let y = 0; y < 242; y += 1) {
    for (let x = 0; x < 320; x += 1) {
      const on = (x + y) % 2 ? 255 : 0;
      HEAPU8.set([on, x % 3 ? 255 - on : (x * 5 + y) & 255, y % 2 ? 40 : 200, 255], (y * 320 + x) * 4);
    }
  }
  return {
    HEAPU8, HEAP16: new Int16Array(HEAPU8.buffer),
    UTF8ToString(pointer) {
      let value = "";
      let at = pointer;
      while (HEAPU8[at] !== 0) value += String.fromCharCode(HEAPU8[at++]);
      return value;
    },
    lengthBytesUTF8: text => encoder.encode(text).length,
    stringToUTF8(text, pointer, maxBytes) {
      const bytes = encoder.encode(text);
      const length = Math.min(bytes.length, Math.max(0, maxBytes - 1));
      HEAPU8.set(bytes.subarray(0, length), pointer);
      HEAPU8[pointer + length] = 0;
    },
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

// Helpers for one page: text, file pickers, clicks and frames.
function pageApi(page, errors) {
  const text = selector => page.evaluate(
    `document.querySelector(${JSON.stringify(selector)}).textContent`);
  const status = () => text("#status");
  const save = () => text("#save");
  const choose = async (file, selector = "#file") => {
    const { root } = await page.send("DOM.getDocument");
    const { nodeId } = await page.send("DOM.querySelector", { nodeId: root.nodeId, selector });
    await page.send("DOM.setFileInputFiles", { nodeId, files: [file] });
  };
  const says = wanted => waitFor(async () => await status() === wanted, `status "${wanted}"`)
    .catch(async error => { throw new Error(`${error.message}; it says "${await status()}"`); });
  const saveSays = wanted => waitFor(async () => await save() === wanted, `save line "${wanted}"`)
    .catch(async error => { throw new Error(`${error.message}; it says "${await save()}"`); });
  const saveContains = fragment => waitFor(
    async () => (await save()).includes(fragment), `save line containing "${fragment}"`)
    .catch(async error => { throw new Error(`${error.message}; it says "${await save()}"`); });
  const statusContains = fragment => waitFor(
    async () => (await status()).includes(fragment), `status containing "${fragment}"`)
    .catch(async error => { throw new Error(`${error.message}; it says "${await status()}"`); });
  const pendingText = () => text("#pending");
  const pendingContains = fragment => waitFor(
    async () => (await pendingText()).includes(fragment),
    `pending line containing "${fragment}"`)
    .catch(async error => { throw new Error(`${error.message}; it says "${await pendingText()}"`); });
  // The page names the detected system, never the file.
  const PLAYING = {
    a78: "Playing your Atari 7800 game.",
    nes: "Playing your NES game.",
  };
  const play = async (file, system = "a78") => {
    await choose(file);
    await says(PLAYING[system]);
  };
  const chooseImport = file => choose(file, "#import-file");
  const pointAt = selector => page.evaluate(`(() => {
    const button = document.querySelector(${JSON.stringify(selector)});
    button.scrollIntoView({ block: "nearest" });
    const rect = button.getBoundingClientRect();
    return { x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 };
  })()`);
  // A real pointer click, which counts as a user gesture.
  const click = async selector => {
    const { x, y } = await pointAt(selector);
    for (const type of ["mousePressed", "mouseReleased"]) {
      await page.send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
    }
  };
  // Holds a momentary console control; `during` samples the page mid-hold.
  const hold = async (selector, ms = 400, during = null) => {
    const { x, y } = await pointAt(selector);
    await page.send("Input.dispatchMouseEvent",
      { type: "mousePressed", x, y, button: "left", clickCount: 1 });
    await delay(ms);
    const result = during ? await during() : null;
    await page.send("Input.dispatchMouseEvent",
      { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
    return result;
  };
  // Returns the status synchronously, before the reload can replace it.
  const setRegion = value => page.evaluate(`(() => {
    const select = document.querySelector("#region");
    select.value = ${JSON.stringify(value)};
    select.dispatchEvent(new Event("change"));
    return document.querySelector("#status").textContent;
  })()`);
  const key = (type, code, keyCode) => page.send("Input.dispatchKeyEvent",
    { type, code, key: code, windowsVirtualKeyCode: keyCode });
  const frames = () => page.evaluate(
    "new Promise(done => requestAnimationFrame(() => requestAnimationFrame(() => done(true))))");
  return {
    page, errors, status, save, says, saveSays, saveContains, statusContains,
    pendingText, pendingContains, choose, chooseImport, play, click, hold, setRegion,
    key, frames, text, PLAYING,
  };
}

// Adds the observer, navigates and waits for the page.
async function attachPage(page, url) {
  const errors = [];
  page.onEvent((method, params) => {
    if (method === "Runtime.exceptionThrown") errors.push(params.exceptionDetails.text);
    if (method === "Runtime.consoleAPICalled" && ["error", "assert"].includes(params.type)) {
      errors.push(params.args.map(arg => arg.value ?? arg.description).join(" "));
    }
    if (method === "Log.entryAdded" && params.entry.level === "error") {
      errors.push(`${params.entry.text} ${params.entry.url ?? ""}`);
    }
  });
  await page.send("Runtime.enable");
  await page.send("Log.enable");
  await page.send("Page.enable");
  await page.send("Page.bringToFront"); // headless fullscreen needs a focused page
  await page.send("Page.addScriptToEvaluateOnNewDocument", { source: OBSERVE });
  await page.send("Page.navigate", { url });
  await waitFor(() => page.evaluate(
    "document.readyState === 'complete' && document.documentElement.dataset.player === 'ready'"), "the page");
  return pageApi(page, errors);
}

// A page in its own Chrome, with the player loaded and errors collected.
async function openPlayer(url,
  { autoplay = true, window = false, ratio, size = "1280,900" } = {}) {
  const chrome = await launchChrome([
    `--window-size=${size}`,
    // A real device scale factor. DevTools emulation is no substitute: under it
    // Chrome lays out in CSS pixels and reports the box in them.
    ...(ratio ? [`--force-device-scale-factor=${ratio}`] : []),
    ...(autoplay ? ["--autoplay-policy=no-user-gesture-required"] : []),
    // A headed window that opens behind another one is treated as occluded:
    // Chrome stops requestAnimationFrame, the player stops producing frames and
    // audio, and the measurement collects no reports. These keep the page live
    // whether or not the window is frontmost.
    ...(window ? ["--disable-backgrounding-occluded-windows", "--disable-renderer-backgrounding"] : []),
  ], { headed: window });
  browsers.push(chrome);
  const player = await attachPage(chrome.page, url);
  player.newPage = async target => attachPage(await chrome.newPage("about:blank"), target);
  player.close = chrome.close;
  player.pid = chrome.pid;
  return player;
}

// One source pixel from the middle of the picture, as a string.
const pixel = page => page.evaluate(`(() => {
  const canvas = document.querySelector("#screen");
  return String(canvas.getContext("2d").getImageData(canvas.width >> 1, canvas.height >> 1, 1, 1).data);
})()`);

// The whole drawn picture, so a frozen tab can be compared exactly.
const picture = page => page.evaluate("document.querySelector('#screen').toDataURL()");

// The libfuturo-saves rows, read from the page's own IndexedDB.
async function readSaves(page, { full = false } = {}) {
  return page.evaluate(`(async () => {
    const names = await (indexedDB.databases ? indexedDB.databases() : Promise.resolve([]))
      .then(list => list.map(entry => entry.name)).catch(() => []);
    if (!names.includes("libfuturo-saves")) return [];
    const database = await new Promise((resolve, reject) => {
      const request = indexedDB.open("libfuturo-saves");
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    try {
      const rows = await new Promise((resolve, reject) => {
        const transaction = database.transaction("saves", "readonly");
        const get = transaction.objectStore("saves").getAll();
        get.onsuccess = () => resolve(get.result);
        get.onerror = () => reject(get.error);
      });
      return rows.map(row => ({
        revision: row.revision,
        saveFormat: row.saveFormat,
        extentBytes: row.extentBytes,
        payloadLength: row.payload?.length ?? 0,
        firstByte: row.payload?.[0] ?? null,
        lastByte: row.payload?.[row.payload.length - 1] ?? null,
        payload: ${full} ? Array.from(row.payload ?? []) : undefined,
        history: (row.history ?? []).map(entry => ({
          revision: entry.revision,
          committedAt: entry.committedAt,
          payload: ${full} ? Array.from(entry.payload ?? []) : undefined,
        })),
      }));
    } finally {
      database.close();
    }
  })()`);
}

async function setDownloads(page, directory) {
  try {
    await page.send("Browser.setDownloadBehavior",
      { behavior: "allow", downloadPath: directory, eventsEnabled: true });
  } catch {
    await page.send("Page.setDownloadBehavior", { behavior: "allow", downloadPath: directory });
  }
}

async function waitForDownload(directory, timeoutMs = 15000) {
  return waitFor(async () => {
    const names = await readdir(directory).catch(() => []);
    const name = names.find(entry => entry.endsWith(".sav"));
    if (!name) return null;
    const path = join(directory, name);
    return { name, path, bytes: await readFile(path) };
  }, "a .sav download", timeoutMs);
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

// The patterned picture. The stand-in core draws the same frame every time, so
// it is stable without pausing (a 7800 Pause is a console switch now).
async function openPicture(url, options) {
  const player = await openPlayer(url, options);
  const file = join(scratch, "pattern.a78");
  await writeFile(file, Buffer.from("\0ATARI7800"));
  await player.play(file, "a78");
  return player;
}

async function pictureChecks() {
  // The worker imports the core module in its own context, where DevTools Fetch
  // interception does not reach. Serve the synthetic pattern core as a real file
  // in a copy of the release folder instead.
  const patternRoot = join(scratch, "pattern");
  await cp(join(ROOT, "build/browser-player/dist"), patternRoot, { recursive: true });
  await writeFile(join(patternRoot, "libfuturo-a7800.mjs"), PATTERN_CORE);
  const patternServer = await createStaticServer({ root: patternRoot, port: 0, headers: false });
  const url = `http://127.0.0.1:${patternServer.address().port}`;
  try {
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
  } finally {
    patternServer.closeAllConnections?.();
    await new Promise(done => patternServer.close(done));
  }
}

async function pageChecks(url) {
  const player = await openPlayer(url);
  const { page } = player;
  const disabled = () => page.evaluate(
    "['pause', 'reset', 'mute', 'sharp', 'fullscreen', 'select', 'left-difficulty', "
    + "'right-difficulty', 'region', 'savekey'].map(id => document.getElementById(id).disabled)");
  // One source pixel from the middle of the picture, as a string.
  const colour = () => page.evaluate(`(() => {
    const canvas = document.querySelector("#screen");
    return String(canvas.getContext("2d").getImageData(canvas.width >> 1, canvas.height >> 1, 1, 1).data);
  })()`);
  const changes = (from, what) => waitFor(async () => await colour() !== from, what, 3000);
  const returns = (to, what) => waitFor(async () => await colour() === to, what, 3000);

  await check("empty state", async () => {
    assert.equal(await player.status(),
      "No game loaded. Choose a .nes, .a78 or .bin file to play.");
    assert.ok((await disabled()).every(Boolean), "a control is enabled with no game");
    assert.equal(await player.text("#hint"), "Choose a game file to start.");
    assert.equal(await page.evaluate("document.querySelector('#save-panel').hidden"), true);
    assert.equal(await page.evaluate(
      "getComputedStyle(document.querySelector('#screen')).visibility"), "hidden");
    assert.equal(await page.evaluate("document.getElementById('sharp').disabled"), true);
    assert.equal(await page.evaluate("document.getElementById('fullscreen').disabled"), true);
    // The initial page names neither system and does not promise saving for
    // games that have no battery.
    assert.equal(await page.evaluate("document.title"), "LibFuturo Player");
    assert.equal(await player.text("h1"), "LibFuturo Player");
    assert.ok((await page.evaluate("document.querySelector('footer').textContent"))
      .includes("Progress is saved for games with a battery save or SaveKey"));
  });

  await check("a chosen file loads and plays with sound", async () => {
    await player.play(fixtures.input, "a78");
    assert.ok((await page.evaluate("__states")).includes("Loading game..."), "no loading line");
    // The whole console group is disabled while the cartridge loads.
    assert.deepEqual(await page.evaluate("__loadingDisabled"), Array(10).fill(true));
    assert.equal(await page.evaluate("document.getElementById('file').disabled"), false);
    assert.deepEqual(await disabled(), Array(10).fill(false));
    await waitFor(async () => (await colour()) !== "0,0,0,255", "a picture");
    await waitFor(() => page.evaluate("__audio.contexts[0]?.state === 'running'"), "running audio");
    await waitFor(() => page.evaluate("__ring?.received > 24000"), "PCM in the worklet");
    assert.equal(await page.evaluate("document.activeElement.id"), "screen");
  });

  await check("the worker starts from the fixed core-worker name", async () => {
    // The dev folder names files directly; the manifest still names the worker
    // role, so a manifest/route regression is caught before the release copy.
    const manifest = await (await fetch(`${url}/manifest.json`)).json();
    const workerFile = manifest.files.find(file => file.role === "worker");
    assert.ok(workerFile, "the manifest names no worker");
    assert.equal(workerFile.name, "core-worker.mjs", "the worker is not the fixed name");
    await waitFor(() => page.evaluate(
      "document.documentElement.dataset.worker === 'ready'"), "the worker", 5000);
    assert.equal(await page.evaluate("crossOriginIsolated"), false,
      "the dev page became cross-origin isolated");
  });

  await check("no underruns or drops for 10 s after warm-up", async () => {
    await delay(2000);
    const before = await page.evaluate("__ring");
    await delay(10000);
    const after = await page.evaluate("__ring");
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
    // The play configuration resolves ports automatically, so the image needs
    // a ProLine header to present a second button.
    await player.play(fixtures.twoButtonProline, "a78");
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
      const stopped = await page.evaluate("__ring?.received ?? 0");
      await delay(1500);
      assert.equal(await page.evaluate("__ring?.received ?? 0"), stopped, "sound while away");
      const pushed = await page.evaluate(`(async () => {
        const from = __ring?.received ?? 0;
        const started = performance.now();
        ${back};
        await new Promise(done => setTimeout(done, 500));
        return { samples: (__ring?.received ?? 0) - from, seconds: (performance.now() - started) / 1000 };
      })()`);
      await player.says(player.PLAYING.a78);
      const limit = (pushed.seconds + 0.1) * 48000;
      assert.ok(pushed.samples > 0 && pushed.samples < limit,
        `${pushed.samples} samples in ${pushed.seconds} s`);
    });
  }

  await check("Mute works and a 7800 Pause stays a console switch", async () => {
    await player.click("#mute");
    assert.equal(await player.text("#mute"), "Unmute");
    assert.equal(await page.evaluate("__audio.gains[0].gain.value"), 0);
    await player.click("#mute");
    assert.equal(await page.evaluate("__audio.gains[0].gain.value"), 1);
    // A 7800 Pause is momentary; the host keeps running and the label stays.
    await player.click("#pause");
    assert.equal(await player.text("#pause"), "Pause");
    assert.equal(await player.status(), player.PLAYING.a78);
    assert.equal(await page.evaluate("document.activeElement.id"), "screen");
  });

  const rejected = [
    ["an unreadable file", "noise.a78", Buffer.alloc(4096, 7),
      "This file is not a game that can be loaded. Choose another .nes, .a78 or .bin file."],
    ["an oversize file", "huge.a78", Buffer.alloc(1048705),
      "This cartridge is not supported: the file is too large. Choose another .nes, .a78 or .bin file."],
    ["an oversize NES file", "huge.nes", Buffer.alloc(64 * 1024 * 1024 + 1),
      "This cartridge is not supported: the file is too large. Choose another .nes, .a78 or .bin file."],
  ];
  for (const [what, name, bytes, copy] of rejected) {
    await check(`${what} gives its reason, then a good file plays`, async () => {
      const file = join(scratch, name);
      await writeFile(file, bytes);
      await player.choose(file);
      await player.says(copy);
      assert.equal(await page.evaluate("document.querySelector('#status').getAttribute('role')"), "alert");
      assert.ok((await disabled()).every(Boolean), "a control is enabled on an error");
      await player.play(fixtures.input, "a78");
      assert.equal(await page.evaluate("document.querySelector('#status').getAttribute('role')"), "status");
    });
  }

  await check("a long file name is not rendered and does not scroll sideways", async () => {
    const name = `${"long_name_".repeat(20)}.a78`;
    const file = join(scratch, name);
    await writeFile(file, await readFile(fixtures.input));
    await page.send("Emulation.setDeviceMetricsOverride",
      { width: 480, height: 700, deviceScaleFactor: 1, mobile: false });
    await player.play(file, "a78");
    assert.equal((await page.evaluate("document.body.textContent")).includes("long_name_"), false,
      "the file name is in the page");
    assert.ok(await page.evaluate("document.documentElement.scrollWidth <= innerWidth"), "scrolls sideways");
    await page.send("Emulation.clearDeviceMetricsOverride");
  });

  await check("a 320 px viewport does not scroll sideways", async () => {
    await page.send("Emulation.setDeviceMetricsOverride",
      { width: 320, height: 568, deviceScaleFactor: 1, mobile: false });
    await player.play(fixtures.input, "a78");
    await delay(100);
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
    assert.ok((await disabled()).every(Boolean), "a control is enabled on an error");
  };
  const palNesCopy = "This cartridge is not supported: PAL cartridges are not supported. Choose another .nes, .a78 or .bin file.";

  await check("a PAL iNES 1 NES file gives its reason",
    () => refuse("pal", "pal.nes", palNesCopy));
  await check("a PAL NES 2.0 file gives its reason",
    () => refuse("palNes2", "pal-nes2.nes", palNesCopy));
  await check("an unsupported NES mapper gives its reason",
    () => refuse("unsupported", "unsupported.nes",
      "This cartridge is not supported: this cartridge type is not supported. Choose another .nes, .a78 or .bin file."));

  await check("a NES cartridge shows only Pause and Reset", async () => {
    await player.play(fixtures.nesInput, "nes");
    await waitFor(async () => (await colour()) !== "0,0,0,255", "a NES picture");
    // The first non-black frame can still be the PPU's reset backdrop; let the
    // cartridge's own palette settle before taking the idle picture.
    await delay(300);
    assert.equal(await page.evaluate("document.getElementById('reset').hidden"), false);
    assert.equal(await page.evaluate("document.getElementById('pause').hidden"), false);
    for (const id of ["select-group", "difficulty-group", "region-group", "savekey-group"]) {
      assert.equal(await page.evaluate(`document.getElementById('${id}').hidden`), true, id);
    }
    assert.equal(await page.evaluate("document.title"), "LibFuturo NES Player");
    await waitFor(() => page.evaluate("__ring?.received > 0"), "NES PCM in the worklet");
    const idle = await colour();
    await player.key("rawKeyDown", "ArrowUp", 38);
    await changes(idle, "the held NES key");
    await player.key("keyUp", "ArrowUp", 38);
    await returns(idle, "the NES release");
  });

  await check("a NES Pause is a host toggle with Resume", async () => {
    await player.click("#pause");
    await player.says("Paused. Select Resume to continue.");
    assert.equal(await player.text("#pause"), "Resume");
    await player.click("#pause");
    await player.says(player.PLAYING.nes);
  });

  await check("a .a78 load still works after a NES game", async () => {
    await player.play(fixtures.input, "a78");
    assert.equal(await page.evaluate("document.title"), "LibFuturo Atari 7800 Player");
    assert.equal(await page.evaluate("document.getElementById('reset').hidden"), false);
    for (const id of ["select-group", "difficulty-group", "region-group", "savekey-group"]) {
      assert.equal(await page.evaluate(`document.getElementById('${id}').hidden`), false, id);
    }
    await waitFor(async () => (await colour()) !== "0,0,0,255", "the 7800 picture");
  });

  await check("a PAL .a78 plays and sizes the screen for PAL", async () => {
    await player.play(fixtures.palA78, "a78");
    assert.equal(await page.evaluate("document.querySelector('#region').value"), "auto");
    assert.equal(await player.text("#region-hint"), "From cartridge: PAL");
    assert.equal(await page.evaluate(
      "getComputedStyle(document.querySelector('.screen')).minHeight"), "292px");
    await waitFor(async () => (await colour()) !== "0,0,0,255", "a PAL picture");
  });

  await check("a Region change reloads the game", async () => {
    await player.play(fixtures.input, "a78");
    assert.equal(await player.setRegion("pal"), "Reloading game...");
    await player.says(player.PLAYING.a78);
    assert.equal(await page.evaluate("document.querySelector('#region').value"), "pal");
    assert.equal(await player.text("#region-hint"), "Selected: PAL");
    assert.equal(await page.evaluate(
      "getComputedStyle(document.querySelector('.screen')).minHeight"), "292px");
  });

  await check("both difficulty switches change the picture", async () => {
    await player.play(fixtures.difficultyA, "a78");
    await delay(300);
    const idle = await colour();
    await player.click("#left-difficulty");
    await changes(idle, "the left difficulty switch");
    assert.equal(await player.text("#left-difficulty"), "Left difficulty A");
    assert.equal(await page.evaluate(
      "document.querySelector('#left-difficulty').getAttribute('aria-pressed')"), "true");
    await player.click("#left-difficulty");
    await returns(idle, "the left difficulty release");
    await player.click("#right-difficulty");
    await changes(idle, "the right difficulty switch");
    await player.click("#right-difficulty");
    await returns(idle, "the right difficulty release");
  });

  await check("a held 7800 Pause changes the picture and returns", async () => {
    await player.play(fixtures.pause, "a78");
    await delay(300);
    const idle = await colour();
    const held = await player.hold("#pause", 300, colour);
    assert.notEqual(held, idle, "the held Pause did not change the picture");
    await returns(idle, "the Pause release");
    assert.equal(await player.text("#pause"), "Pause");
  });

  await check("a held 7800 Select changes the picture and returns", async () => {
    await player.play(fixtures.select, "a78");
    await delay(300);
    const idle = await colour();
    const held = await player.hold("#select", 300, colour);
    assert.notEqual(held, idle, "the held Select did not change the picture");
    await returns(idle, "the Select release");
  });

  await check("a headerless .bin asks for a region before loading", async () => {
    await player.play(fixtures.input, "a78");
    const seen = await page.evaluate("__states.length");
    await player.choose(fixtures.headerlessBin);
    await player.pendingContains("This game file has no region header.");
    // Nothing loads until a region is chosen: the previous game stays.
    assert.ok(!(await page.evaluate("__states")).slice(seen).includes("Loading game..."),
      "the headerless image loaded before a choice");
    assert.equal(await player.status(), player.PLAYING.a78);
    assert.equal(await page.evaluate(
      "document.querySelector('#pending button[data-action=\"ntsc\"]') !== null"), true);
    assert.equal(await page.evaluate(
      "document.querySelector('#pending button[data-action=\"pal\"]') !== null"), true);
    await player.click('#pending button[data-action="ntsc"]');
    await player.says(player.PLAYING.a78);
    assert.equal(await page.evaluate("document.querySelector('#region').value"), "ntsc");
    assert.equal(await page.evaluate("document.querySelector('#region').options[0].disabled"), true);
  });

  await check("Cancel on the region prompt returns focus to the file input", async () => {
    await player.choose(fixtures.headerlessBin);
    await player.pendingContains("This game file has no region header.");
    await player.click('#pending button[data-action="cancel"]');
    assert.equal(await page.evaluate("document.activeElement.id"), "file");
    assert.equal(await page.evaluate("document.querySelector('#pending').hidden"), true);
  });

  await check("no console errors", () => assert.deepEqual(player.errors, []));
  if (process.env.SMOKE_SCREENSHOT) {
    await player.play(fixtures.input, "a78");
    await delay(300);
    const { data } = await page.send("Page.captureScreenshot", { format: "png" });
    await writeFile(process.env.SMOKE_SCREENSHOT, Buffer.from(data, "base64"));
  }
  await player.close();
}

async function saveJourneys(url) {
  await check("a reload restores the committed save before the first advance and continues", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      const before = (await readSaves(player.page))[0];
      assert.equal(before.extentBytes, 8192);
      assert.ok(before.firstByte > 0);
      await player.page.send("Page.reload");
      await waitFor(() => player.page.evaluate(
        "document.readyState === 'complete' && document.documentElement.dataset.player === 'ready'"), "the reloaded page");
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      const after = (await readSaves(player.page))[0];
      assert.equal(after.extentBytes, 8192);
      assert.ok(after.firstByte > before.firstByte,
        `first byte ${after.firstByte} did not advance past ${before.firstByte}`);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("two tabs both play, only the first writes and the second picture is unchanged", async () => {
    const one = await openPlayer(url);
    try {
      await one.play(fixtures.battery, "nes");
      await one.saveSays("Saved");
      await waitFor(async () => (await pixel(one.page)) !== "0,0,0,255", "the first picture");
      await waitFor(() => one.page.evaluate("__ring?.received > 0"), "first-tab audio");

      const two = await one.newPage(url);
      await two.play(fixtures.battery, "nes");
      await two.saveContains("Saves are off in this tab");
      assert.equal(await two.page.evaluate("document.querySelector('#export').disabled"), true);
      assert.equal(await two.page.evaluate("document.querySelector('#import').disabled"), true);
      assert.equal(await two.page.evaluate("document.querySelector('#delete-save').disabled"), true);
      await waitFor(async () => (await pixel(two.page)) !== "0,0,0,255", "the second picture");
      await waitFor(() => two.page.evaluate("__ring?.received > 0"), "second-tab audio");

      await two.click("#pause");
      await two.says("Paused. Select Resume to continue.");
      const frozen = await picture(two.page);
      const before = (await readSaves(two.page))[0];
      await one.page.send("Page.bringToFront");
      await waitFor(async () => {
        const row = (await readSaves(two.page))[0];
        return row && row.revision !== before.revision;
      }, "the first tab's commit", 5000);
      assert.equal(await picture(two.page), frozen, "the second tab's picture changed");
      const row = (await readSaves(two.page))[0];
      assert.equal(row.extentBytes, 8192);
      assert.equal(await two.text("#save"),
        "Saves are off in this tab because another tab is playing this game.");
      assert.deepEqual(one.errors, []);
      assert.deepEqual(two.errors, []);
    } finally {
      await one.close();
    }
  });

  await check("export writes the live .sav bytes and import refuses, confirms and backs up", async () => {
    const downloads = join(scratch, "downloads");
    await mkdir(downloads, { recursive: true });
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      await player.click("#pause");
      await player.says("Paused. Select Resume to continue.");
      const row = (await readSaves(player.page, { full: true }))[0];
      await setDownloads(player.page, downloads);
      await player.click("#export");
      const download = await waitForDownload(downloads);
      assert.equal(download.name, "battery.sav");
      assert.equal(download.bytes.length, 8192);
      assert.equal(download.bytes[0], row.firstByte);

      const wrong = join(scratch, "wrong.sav");
      await writeFile(wrong, Buffer.alloc(4096, 1));
      await player.chooseImport(wrong);
      await player.statusContains("not the right size");
      assert.equal((await readSaves(player.page))[0].revision, row.revision);

      // The declared size is refused before the file is buffered.
      const huge = join(scratch, "huge.sav");
      await writeFile(huge, Buffer.alloc(2 * 1024 * 1024, 1));
      await player.chooseImport(huge);
      await player.statusContains("not the right size");
      assert.equal((await readSaves(player.page))[0].revision, row.revision);

      const changed = Buffer.from(download.bytes);
      changed[changed.length - 1] ^= 0x5a;
      const imported = join(scratch, "imported.sav");
      await writeFile(imported, changed);
      await player.chooseImport(imported);
      await player.pendingContains(
        "Import this save for your NES game? Your current save is backed up first.");
      await player.click('#pending button[data-action="confirm"]');
      await waitFor(async () => {
        const now = (await readSaves(player.page, { full: true }))[0];
        return now && now.payload[8191] === changed[8191];
      }, "the imported payload", 10000);
      const afterImport = (await readSaves(player.page, { full: true }))[0];
      assert.ok(afterImport.history.some(entry => entry.revision === row.revision),
        "the pre-import copy was not backed up");

      await player.click("#pause");
      await player.says("Paused. Select Resume to continue.");
      const current = (await readSaves(player.page, { full: true }))[0];
      const same = join(scratch, "same.sav");
      await writeFile(same, Buffer.from(current.payload));
      await player.chooseImport(same);
      await player.saveSays("That is already your saved game.");
      const afterSame = (await readSaves(player.page, { full: true }))[0];
      assert.equal(afterSame.revision, current.revision);
      assert.equal(afterSame.history.length, current.history.length);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("an earlier history copy restores with a backup", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      const first = (await readSaves(player.page))[0];
      await waitFor(async () => {
        const row = (await readSaves(player.page))[0];
        return row && row.revision !== first.revision;
      }, "a second commit", 5000);
      await player.click("#pause");
      await player.says("Paused. Select Resume to continue.");
      const current = (await readSaves(player.page, { full: true }))[0];
      assert.ok(current.history.length >= 1, "no earlier copy");
      const earlier = current.history[0];
      await waitFor(() => player.page.evaluate(
        `!!document.querySelector('#history button[data-revision="${earlier.revision}"]')`),
      "the earlier save button");
      await player.click(`#history button[data-revision="${earlier.revision}"]`);
      await player.pendingContains("Restore the save from");
      await player.click('#pending button[data-action="confirm"]');
      await waitFor(async () => {
        const row = (await readSaves(player.page, { full: true }))[0];
        return row && row.payload.join(",") === earlier.payload.join(",");
      }, "the restored payload", 10000);
      const restored = (await readSaves(player.page, { full: true }))[0];
      assert.ok(restored.history.some(entry => entry.revision === current.revision),
        "the pre-restore copy was not backed up");
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("deleting the stored save turns saving off and keeps it off", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      await player.click("#delete-save");
      await player.pendingContains("Delete the stored save for");
      await player.click('#pending button[data-action="confirm"]');
      await player.saveSays("Stored save deleted. Saving is off for this game.");
      assert.equal(await player.page.evaluate("document.querySelector('#export').disabled"), true);
      assert.equal(await player.page.evaluate("document.querySelector('#import').disabled"), true);
      assert.equal(await player.page.evaluate("document.querySelector('#delete-save').disabled"), true);
      // A later state change must not re-report "Saved".
      await player.click("#pause");
      assert.equal(await player.text("#save"), "Stored save deleted. Saving is off for this game.");
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("a damaged row is refused, kept across a reload and the game still plays", async () => {
    const player = await openPlayer(url);
    try {
      const content = await readFile(fixtures.battery);
      const contentSha256 = await sha256Hex(new Uint8Array(content));
      await player.page.evaluate(`(async () => {
        const database = await new Promise((resolve, reject) => {
          const request = indexedDB.open("libfuturo-saves", 1);
          request.onupgradeneeded = () => {
            const opened = request.result;
            if (!opened.objectStoreNames.contains("saves")) {
              opened.createObjectStore("saves",
                { keyPath: ["namespace", "contentSha256", "kind", "slot"] });
            }
          };
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        const payload = new Uint8Array(8192);
        payload[0] = 0x7f;
        const record = {
          namespace: "libfuturo", contentSha256: "${contentSha256}",
          kind: "battery", slot: "0", revision: crypto.randomUUID(),
          saveFormat: "nesturbator-save-ram-v1", extentBytes: 8192,
          payload, payloadDigest: "0".repeat(64), committedAt: new Date().toISOString(),
          provenance: {}, history: [],
        };
        await new Promise((resolve, reject) => {
          const transaction = database.transaction("saves", "readwrite");
          transaction.objectStore("saves").put(record);
          transaction.oncomplete = resolve;
          transaction.onerror = () => reject(transaction.error);
        });
        database.close();
        return true;
      })()`);
      await player.page.send("Page.reload");
      await waitFor(() => player.page.evaluate(
        "document.readyState === 'complete' && document.documentElement.dataset.player === 'ready'"), "the reloaded page");
      await player.play(fixtures.battery, "nes");
      await player.saveContains("damaged or incompatible");
      assert.equal(await player.page.evaluate("document.querySelector('#export').disabled"), true);
      assert.equal(await player.page.evaluate("document.querySelector('#import').disabled"), true);
      assert.equal(await player.page.evaluate("document.querySelector('#delete-save').disabled"), false);
      await waitFor(async () => (await pixel(player.page)) !== "0,0,0,255", "the picture");
      const before = (await readSaves(player.page, { full: true }))[0];

      await player.page.send("Page.reload");
      await waitFor(() => player.page.evaluate(
        "document.readyState === 'complete' && document.documentElement.dataset.player === 'ready'"), "the reloaded page");
      await player.play(fixtures.battery, "nes");
      await player.saveContains("damaged or incompatible");
      const after = (await readSaves(player.page, { full: true }))[0];
      assert.equal(after.revision, before.revision);
      assert.deepEqual(after.payload, before.payload);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("the prior committed row survives a pagehide and an immediate reload", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      const before = (await readSaves(player.page))[0];
      await delay(200);
      await player.page.evaluate("window.dispatchEvent(new Event('pagehide')), true");
      await player.page.send("Page.reload");
      await waitFor(() => player.page.evaluate(
        "document.readyState === 'complete' && document.documentElement.dataset.player === 'ready'"), "the reloaded page");
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      const after = (await readSaves(player.page))[0];
      assert.ok(after, "the prior committed row was lost");
      assert.equal(after.extentBytes, 8192);
      assert.ok(after.firstByte > before.firstByte,
        `first byte ${after.firstByte} did not advance past ${before.firstByte}`);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("a NES Reset power-cycles the cartridge and restores the save", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.battery, "nes");
      await player.saveSays("Saved");
      await player.click("#reset");
      await player.says(player.PLAYING.nes);
      await player.saveContains("Restored your saved game.");
      // The Reset control is not hidden for NES any more.
      assert.equal(await player.page.evaluate("document.getElementById('reset').hidden"), false);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("a declared SaveKey is checked and locked", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.saveKey, "a78");
      assert.equal(await player.page.evaluate("document.querySelector('#savekey').checked"), true);
      assert.equal(await player.page.evaluate("document.querySelector('#savekey').disabled"), true);
      assert.equal(await player.text("#savekey-hint"), "Declared by the cartridge.");
      await player.saveSays("Saved");
      const row = (await readSaves(player.page))[0];
      assert.equal(row.extentBytes, 34816);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("a SaveKey-only game saves, survives a reload and restores", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.saveKeyOnly, "a78");
      await player.saveSays("Saved");
      const before = (await readSaves(player.page, { full: true }))[0];
      assert.equal(before.extentBytes, 32768);
      await player.page.send("Page.reload");
      await waitFor(() => player.page.evaluate(
        "document.readyState === 'complete' && document.documentElement.dataset.player === 'ready'"), "the reloaded page");
      await player.play(fixtures.saveKeyOnly, "a78");
      await player.saveContains("Restored your saved game.");
      // The second run's own commit is what advances the payload.
      await player.saveSays("Saved");
      const after = (await readSaves(player.page, { full: true }))[0];
      assert.equal(after.extentBytes, 32768);
      const changed = after.payload.findIndex((value, index) => value !== before.payload[index]);
      assert.notEqual(changed, -1, "the saved payload did not change across the reload");
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("an HSC-only game says high scores are not saved", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.hscOnly, "a78");
      await player.saveSays("This game has no SaveKey.");
      assert.equal(await player.text("#high-score"), "High scores are not saved for this game.");
      assert.equal(await player.page.evaluate("document.querySelector('#savekey').checked"), false);
      assert.equal(await player.page.evaluate("document.querySelector('#savekey').disabled"), true);
      assert.equal(await player.text("#savekey-hint"), "This cartridge uses a high-score device.");
      assert.equal(await player.page.evaluate("document.querySelector('#export').disabled"), true);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });

  await check("turning SaveKey on reloads the game and enables its saves", async () => {
    const player = await openPlayer(url);
    try {
      await player.play(fixtures.input, "a78");
      assert.equal(await player.page.evaluate("document.querySelector('#savekey').disabled"), false);
      const reloading = await player.page.evaluate(`(() => {
        document.querySelector('#savekey').click();
        return document.querySelector('#status').textContent;
      })()`);
      assert.equal(reloading, "Reloading game...");
      await player.says(player.PLAYING.a78);
      assert.equal(await player.page.evaluate("document.querySelector('#savekey').checked"), true);
      assert.equal(await player.page.evaluate("document.querySelector('#save-panel').hidden"), false);
      assert.equal(await player.page.evaluate("document.querySelector('#export').disabled"), false);
      assert.deepEqual(player.errors, []);
    } finally {
      await player.close();
    }
  });
}

// The release folder from a clean, digested copy, served with no CSP header:
// the page's meta CSP must be enough, and both systems must still play.
async function releaseCheck() {
  const release = join(scratch, "release");
  const copied = await copyDigested(join(ROOT, "build/browser-player/dist"), release);
  const staticServer = await createStaticServer({ root: release, port: 0, headers: false });
  const url = `http://127.0.0.1:${staticServer.address().port}`;
  const player = await openPlayer(url);
  try {
    await check("the release copy runs under its meta CSP with no server header", async () => {
      const html = await readFile(join(release, "index.html"), "utf8");
      const csp = html.indexOf('http-equiv="Content-Security-Policy"');
      assert.ok(csp >= 0 && csp < html.indexOf("<link") && csp < html.indexOf("<script"));
      const response = await fetch(url);
      assert.equal(response.headers.get("content-security-policy"), null);
      assert.ok(copied.files.some(file => file.role === "page"));
      assert.equal(await player.page.evaluate("!!document.querySelector('#file')"), true);
    });
    await check("the release copy plays NES and 7800 games", async () => {
      await player.play(fixtures.nesInput, "nes");
      await player.says(player.PLAYING.nes);
      await player.play(fixtures.input, "a78");
      await player.says(player.PLAYING.a78);
      assert.deepEqual(player.errors, []);
    });
    await check("the release worker starts from its digest-renamed manifest name", async () => {
      // The manifest is the copied one, so this proves the digest rename, the
      // meta-CSP route and the ready signal together.
      const workerFile = copied.files.find(file => file.role === "worker");
      assert.ok(workerFile, "the manifest names no worker");
      assert.equal(workerFile.name, `core-worker.${workerFile.sha256.slice(0, 16)}.mjs`,
        "the worker name is not the digest-renamed core-worker file");
      await waitFor(() => player.page.evaluate(
        "document.documentElement.dataset.worker === 'ready'"), "the release worker", 5000);
      assert.equal(await player.page.evaluate("crossOriginIsolated"), false,
        "the release page became cross-origin isolated");
    });
    await check("the release copy saves a SaveKey game and restores it", async () => {
      await player.play(fixtures.saveKeyOnly, "a78");
      await player.saveSays("Saved");
      const before = (await readSaves(player.page, { full: true }))[0];
      await player.page.send("Page.reload");
      await waitFor(() => player.page.evaluate(
        "document.readyState === 'complete' && document.documentElement.dataset.player === 'ready'"),
        "the reloaded release page");
      await player.play(fixtures.saveKeyOnly, "a78");
      await player.saveContains("Restored your saved game.");
      await player.saveSays("Saved");
      const after = (await readSaves(player.page, { full: true }))[0];
      assert.equal(after.extentBytes, 32768);
      assert.notEqual(
        after.payload.findIndex((value, index) => value !== before.payload[index]), -1,
        "the saved payload did not change across the reload");
      assert.deepEqual(player.errors, []);
    });
  } finally {
    await player.close();
    await new Promise(done => staticServer.close(done));
  }
}

async function blockedSoundCheck(url) {
  const player = await openPlayer(url, { autoplay: false });
  await player.choose(fixtures.input);
  await check("blocked sound: the game runs and Turn on sound starts it", async () => {
    // Blocked sound is reported up to 250 ms after "Playing", so wait for it.
    await waitFor(async () => await player.status() === "Playing without sound. Select Turn on sound.",
      "the blocked-sound status", 5000);
    await player.click("#sound");
    await player.says(player.PLAYING.a78);
    assert.ok(await player.page.evaluate("document.querySelector('#sound').hidden"));
    await waitFor(() => player.page.evaluate("__ring?.received > 0"), "PCM");
  });
  await player.close();
}

// One run of 30 s: the display's refresh rate, emulated time against wall time
// (samples at 48 kHz between worklet reports), and underruns after warm-up.
async function measure(url) {
  const player = await openPlayer(url, { window: headed });
  const { page } = player;
  // A headed window can open behind another one; Chrome then treats the page as
  // hidden and suspends audio, so the run collects no reports. Bring it forward
  // and prove the page is visible before sampling.
  if (headed) await page.send("Page.bringToFront");
  await check("the measurement page is visible", async () => {
    assert.equal(await page.evaluate("document.visibilityState"), "visible");
  });
  await player.play(fixtures.input, "a78");
  await player.click("#mute"); // the fixture plays a constant tone; keep it silent
  await delay(3000);
  let run;
  let summary;
  // A run with no audio reports (blocked autoplay, worklet failure) is a
  // recorded failure, not an uncaught TypeError inside summarize.
  await check("the measurement collected audio reports", async () => {
    run = await page.evaluate(`(async () => {
      const intervals = [];
      const states = window.__states.length;
      const first = __rings.length;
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
      const reports = __rings.slice(first);
      return {
        refresh: 1000 / intervals[intervals.length >> 1], intervals: intervals.length,
        start: reports[0], end: reports.at(-1), interrupted: window.__states.slice(states),
        fills: reports.map(report => report.fill).sort((a, b) => a - b),
        baseLatency: __audio.contexts[0].baseLatency, outputLatency: __audio.contexts[0].outputLatency,
      };
    })()`);
    summary = summarize(run, { headed, source: "v2.6 shipped page (build/browser-player/dist)" });
    return `${summary.seconds.toFixed(1)} s`;
  });
  if (summary === undefined) {
    await player.close();
    return;
  }
  const latency = value => (value === null ? "not reported" : `${value.toFixed(1)} ms`);
  console.log(`measured ${summary.seconds.toFixed(1)} s ${headed ? "in a visible window" : "HEADLESS (does not count)"}: `
    + `display ${run.refresh.toFixed(3)} Hz (${run.intervals} refreshes), speed ${summary.speed.toFixed(5)}, `
    + `underruns ${summary.underruns}, drops ${summary.drops} after warm-up`);
  console.log(`ring fill median ${summary.ringMedianMs.toFixed(1)} ms, min ${summary.ringMinMs.toFixed(1)} ms, `
    + `max ${summary.ringMaxMs.toFixed(1)} ms; baseLatency ${latency(summary.baseLatencyMs)}, `
    + `outputLatency ${latency(summary.outputLatencyMs)} `
    + `(browser-reported estimates, not measurements)`);
  let passed = false;
  await check("speed within 0.5%, no underruns or drops", () => {
    assert.deepEqual(run.interrupted, [], "the game was interrupted; run again without touching the window");
    assert.ok(summary.seconds >= 29, `only ${summary.seconds} s of reports`);
    assert.ok(Math.abs(summary.speed - 1) <= 0.005, `speed ${summary.speed}`);
    assert.equal(summary.underruns, 0, "underruns");
    assert.equal(summary.drops, 0, "drops");
    passed = true;
  });
  // Written only after the gate has evaluated. `passed` records the verdict, so
  // a consumer cannot mistake a failed run for a valid baseline.
  if (jsonPath) await writeSummary(jsonPath, { ...summary, passed });
  // The one headed key-to-picture capture: the Phase 17 optical probe against
  // the shipped page, compared to the Phase 18 reference (16.0/22.2 ms). It runs
  // once, in the same window, while the worker is still producing (P6, Q4).
  if (headed) {
    await check("key-to-picture is no worse than the Phase 18 reference", async () => {
      const dir = join(ROOT, ".local/phase21");
      await mkdir(dir, { recursive: true });
      console.log("key-to-picture: opening the one headed capture (~90 s); "
        + "the Chrome window will take the screen and receive arrow keys");
      const probe = buildProbe();
      const screen = await runProbe(probe, [
        "--pid", String(player.pid), "--trials", "40", "--seconds", "20",
        "--key", "123", "--alt-key", "124", "--reset-key", "36", "--warmup-ms", "6000",
      ], join(dir, "phase21-screen.json"));
      const analysis = analyzeProbe(screen, {});
      const timing = analysis.key_to_capture_ms;
      const result = {
        trials: 40,
        presses: analysis.presses,
        excluded: analysis.excluded,
        no_response_within_600ms: analysis.no_response_within_600ms,
        n: timing.n ?? 0,
        median: timing.median ?? 0,
        p95: timing.p95 ?? 0,
        workerState: "producing",
        crossOriginIsolated: await page.evaluate("crossOriginIsolated"),
        ringMedianMs: summary.ringMedianMs,
        speed: summary.speed,
        refreshHz: summary.refreshHz,
        underruns: summary.underruns,
        drops: summary.drops,
      };
      // Pass the Phase 18 baseline explicitly; the probe's 58.4/75.0 default is
      // the retired pre-worker reference and must not apply here (W10).
      const comparison = compareKeyPicture(result, { median: 16.0, p95: 22.2 });
      await writeFile(join(dir, "key-picture.json"),
        `${JSON.stringify({ ...result, comparison }, null, 2)}\n`);
      console.log(`key-to-picture: n ${result.n} (${result.excluded} excluded), `
        + `median ${result.median} ms, p95 ${result.p95} ms against 16.0/22.2 ms`);
      assert.equal(result.crossOriginIsolated, false, "crossOriginIsolated");
      assert.ok(result.n >= 30, `only ${result.n} valid presses`);
      assert.equal(comparison.pass, true,
        `key-to-picture failed: ${comparison.failures.join(", ")}`);
      return `n ${result.n}, median ${result.median} ms, p95 ${result.p95} ms`;
    });
  }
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
    await saveJourneys(url);
    await blockedSoundCheck(url);
    await releaseCheck();
    await pictureChecks();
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
