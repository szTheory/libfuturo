#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Headless check of hosted mode (contract v2) in a built release folder: served
// as it ships, and again as a digest-renamed copy, with the page's meta CSP as
// the only policy. Plays the part of the host over lf:command, lf:event and
// lf:save-ack, with project-authored cartridges. No window opens.
//   scripts/play-web.sh --build-only && node scripts/check-hosted-page.mjs [DIR]
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

import { copyDigested } from "../examples/browser-player/make-manifest.mjs";
import { createStaticServer } from "../examples/browser-player/serve.mjs";
import { launchChrome, waitFor } from "../tests/web-module/cdp.mjs";
import { buildFixtures, ROOT } from "../tests/web-module/fixtures.mjs";
import { gbRom } from "./lib/gb-fixtures.mjs";

const SLOW = 60_000; // a loaded machine starts Chrome and a worker slowly
const release = path.resolve(process.argv[2] ?? path.join(ROOT, "build/browser-player/dist"));
if (!fs.existsSync(path.join(release, "manifest.json"))) {
  console.error("Build the release folder first: scripts/play-web.sh --build-only");
  process.exit(2);
}
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");
const fixtures = buildFixtures();
const roms = {
  input: fs.readFileSync(fixtures.nesInput),
  battery: fs.readFileSync(fixtures.battery),
  a78: fs.readFileSync(fixtures.input),
  gb: Buffer.from(gbRom()),
};

// The host side of the contract, installed before the page's own script.
const HOST = `(() => {
  window.__events = [];
  window.__violations = [];
  window.__pads = [];
  navigator.getGamepads = () => window.__pads;
  window.__roms = {};
  document.addEventListener("securitypolicyviolation", event =>
    window.__violations.push(event.violatedDirective + " " + event.blockedURI));
  window.addEventListener("lf:event", event => {
    const detail = event.detail;
    window.__events.push({ ...detail, bytes: detail.bytes?.length });
    if (detail.type !== "save-proposal") return;
    const { id, sessionId, idempotencyKey, saveSha256 } = detail;
    window.__published = Uint8Array.from(detail.bytes);
    window.dispatchEvent(new CustomEvent("lf:save-ack", { detail: {
      contractVersion: 2, id, sessionId, idempotencyKey, saveSha256, ok: true } }));
  });
  let next = 0;
  window.__send = (command, args, extra = {}) => new Promise((resolve, reject) => {
    const id = "request-" + (++next);
    const timer = setTimeout(() => reject(new Error("no reply to " + command)), 45000);
    const listen = event => {
      if (event.detail.type !== "reply" || event.detail.id !== id) return;
      clearTimeout(timer);
      window.removeEventListener("lf:event", listen);
      resolve(event.detail);
    };
    window.addEventListener("lf:event", listen);
    window.dispatchEvent(new CustomEvent("lf:command", {
      detail: { contractVersion: 2, id, command, args, ...extra } }));
  });
})()`;

const CENTRE = `(() => {
  const canvas = document.querySelector("canvas");
  return String(canvas.getContext("2d").getImageData(canvas.width >> 1, canvas.height >> 1, 1, 1).data);
})()`;

async function check(label, folder) {
  const manifestBytes = fs.readFileSync(path.join(folder, "manifest.json"));
  const manifest = JSON.parse(manifestBytes);
  const server = await createStaticServer({ root: folder, port: 0, headers: false });
  const chrome = await launchChrome(["--autoplay-policy=no-user-gesture-required"]);
  const errors = [];
  try {
    const { page } = chrome;
    page.onEvent((method, params) => {
      if (method === "Runtime.exceptionThrown") errors.push(params.exceptionDetails.text);
      if (method === "Runtime.consoleAPICalled" && params.type === "error") {
        errors.push(params.args.map(arg => arg.value ?? arg.description).join(" "));
      }
    });
    await page.send("Page.enable");
    await page.send("Runtime.enable");
    await page.send("Emulation.setDeviceMetricsOverride",
      { width: 1000, height: 800, deviceScaleFactor: 1, mobile: false });
    await page.send("Page.addScriptToEvaluateOnNewDocument", { source: HOST });
    await page.send("Page.navigate",
      { url: `http://127.0.0.1:${server.address().port}/hosted.html?hosted=1` });
    const events = () => page.evaluate("window.__events ?? []");
    const ready = await waitFor(async () =>
      (await events()).find(event => event.type === "ready"), "the ready event", SLOW);
    assert.equal(ready.contractVersion, 2);
    assert.equal(ready.moduleVersion, manifest.moduleVersion);
    assert.deepEqual(ready.capabilities.systems, ["nes"]);
    assert.deepEqual(ready.capabilities.menuModes, ["host"]);
    assert.equal(ready.capabilities.persistentSaveTransfer, true);
    assert.equal(ready.capabilities.maxBytes, 16 * 1024 * 1024);

    for (const [name, bytes] of Object.entries(roms)) {
      await page.evaluate(`window.__roms[${JSON.stringify(name)}] = Uint8Array.from(
        atob(${JSON.stringify(bytes.toString("base64"))}), c => c.charCodeAt(0)); true`);
    }
    const send = (command, sessionId, args = "{}", extra = "{}") => page.evaluate(
      `window.__send(${JSON.stringify(command)}, { sessionId: ${JSON.stringify(sessionId)}, ...${args} }, ${extra})
        .then(reply => ({ ...reply, bytes: reply.bytes?.length }))`);
    const preflight = (sessionId, rom) =>
      send("preflight", sessionId, `{ bytes: window.__roms.${rom} }`);
    const identityOf = rom =>
      ({ contentSha256: sha256(roms[rom]), size: roms[rom].length, system: "nes" });
    const loadGame = async (sessionId, rom) => {
      const identity = identityOf(rom);
      const staged = await preflight(sessionId, rom);
      assert.equal(staged.ok, true, `preflight ${rom}: ${staged.code}`);
      assert.deepEqual(staged.identity, identity);
      const loaded = await send("load", sessionId, JSON.stringify({ identity }));
      assert.equal(loaded.state, "paused");
      assert.equal((await send("set-menu-mode", sessionId, '{ mode: "host" }')).ok, true);
      return staged;
    };
    const press = async (type, code, keyCode) => page.send("Input.dispatchKeyEvent",
      { type, code, key: code, windowsVirtualKeyCode: keyCode });
    const intent = (sessionId, source) => waitFor(async () => (await events()).find(event =>
      event.type === "menu-intent" && event.sessionId === sessionId && event.source === source),
    `the ${source} menu intent`, SLOW);

    // NES only: other systems are refused at preflight and their session retired.
    for (const [sessionId, rom] of [["a78", "a78"], ["gb", "gb"]]) {
      const refused = await preflight(sessionId, rom);
      assert.equal(refused.ok, false, `${rom} must be refused`);
      assert.equal(refused.code, "unsupported");
      assert.equal((await send("status", sessionId)).code, "stale-session");
    }

    // Play, input, the host's menu and the end of a session.
    const staged = await loadGame("play", "input");
    assert.equal(staged.persistentMedia, false);
    assert.equal((await send("resume", "play")).state, "playing");
    const idle = await waitFor(async () => {
      const colour = await page.evaluate(CENTRE);
      return colour !== "0,0,0,255" && colour;
    }, "a picture", SLOW);
    const box = await page.evaluate(`(() => {
      const { left, right, top, bottom } = document.querySelector("canvas").getBoundingClientRect();
      return { left, right: innerWidth - right, top, bottom: innerHeight - bottom };
    })()`);
    assert.ok(box.left >= 0 && box.top >= 0 && box.right >= 0 && box.bottom >= 0, "the picture fits");
    assert.ok(Math.abs(box.left - box.right) <= 1 && Math.abs(box.top - box.bottom) <= 1,
      `the picture is centred: ${JSON.stringify(box)}`);
    await press("keyDown", "ArrowUp", 38);
    await waitFor(async () => await page.evaluate(CENTRE) !== idle, "the picture to answer input", SLOW);
    await press("keyUp", "ArrowUp", 38);
    await press("keyDown", "Escape", 27);
    await press("keyUp", "Escape", 27);
    assert.equal((await intent("play", "keyboard")).state, "paused");
    assert.equal((await send("status", "play")).state, "paused");
    assert.equal((await send("resume", "play")).state, "playing");
    await page.evaluate(`window.__pads = [{ mapping: "standard", connected: true, axes: [0, 0, 0, 0],
      buttons: Array.from({ length: 17 }, (_, index) => ({ pressed: index === 16 })) }]; true`);
    assert.equal((await intent("play", "controller")).state, "paused");
    await page.evaluate("window.__pads = []; true");
    assert.equal((await send("end", "play")).state, "ended");
    assert.equal(await page.evaluate('document.querySelector("canvas").hidden'), true);
    assert.equal((await send("status", "play")).code, "stale-session");
    const sequences = (await events()).filter(event => event.sessionId === "play")
      .map(event => event.sequence);
    assert.deepEqual(sequences, sequences.map((_, index) => index + 1), "one sequence per session");

    // Battery save: publish to the host, then restore it into a new session.
    assert.equal((await loadGame("save", "battery")).persistentMedia, true);
    assert.equal((await send("resume", "save")).state, "playing");
    await waitFor(async () => await page.evaluate(CENTRE) !== "0,0,0,0", "the battery game", SLOW);
    assert.equal((await send("pause", "save")).state, "paused");
    assert.equal((await send("end", "save")).code, "unflushed-save");
    const flushed = await send("flush-save", "save", "{}", '{ idempotencyKey: "first" }');
    assert.equal(flushed.result, "confirmed", flushed.code);
    const published = await page.evaluate(`crypto.subtle.digest("SHA-256", window.__published)
      .then(digest => ({ length: window.__published.length, sha256: Array.from(new Uint8Array(digest),
        byte => byte.toString(16).padStart(2, "0")).join("") }))`);
    assert.deepEqual(published, { length: 8192, sha256: flushed.saveSha256 });
    assert.equal((await send("flush-save", "save", "{}", '{ idempotencyKey: "second" }')).result,
      "unchanged");
    assert.equal((await send("end", "save")).state, "ended");

    await loadGame("restore", "battery");
    const imported = await send("import-save", "restore", JSON.stringify(
      { identity: identityOf("battery"), saveSha256: flushed.saveSha256 }).replace(
      /}$/, ", bytes: window.__published }"));
    assert.equal(imported.ok, true, imported.code);
    const exported = await send("export-save", "restore");
    assert.equal(exported.saveSha256, flushed.saveSha256);
    assert.equal(exported.bytes, 8192);
    assert.equal((await send("end", "restore")).state, "ended");

    assert.deepEqual(await page.evaluate("window.__violations"), []);
    assert.deepEqual(errors, []);
    console.log(`PASS hosted ${label}: contractVersion 2, moduleVersion ${manifest.moduleVersion}, ` +
      `manifest sha256 ${sha256(manifestBytes)}`);
  } finally {
    await chrome.close();
    server.closeAllConnections?.();
    await new Promise(done => server.close(done));
  }
}

const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "libfuturo-hosted-"));
try {
  await check("release folder", release);
  const digested = path.join(scratch, "digested");
  await copyDigested(release, digested);
  await check("digest-renamed copy", digested);
} finally {
  fs.rmSync(scratch, { recursive: true, force: true });
}
