// SPDX-License-Identifier: Apache-2.0
// The native save export table: name sanitizing, the synchronous dialog choice,
// the initiator check and the cancel path. Fake session/download/event objects
// are passed in, so this table never imports Electron.
import test from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { mkdtemp, readFile, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";

const require = createRequire(import.meta.url);
const {
  APP_ORIGIN,
  DEFAULT_NAME,
  sanitizeDefaultName,
  defaultChooseSavePath,
  attachDownloads,
  saveScreenshot,
} = require("../../electron/downloads.cjs");

class FakeSession {
  constructor() {
    this.handlers = new Map();
  }

  on(name, handler) {
    const list = this.handlers.get(name) ?? [];
    list.push(handler);
    this.handlers.set(name, list);
  }

  removeListener(name, handler) {
    const list = this.handlers.get(name) ?? [];
    this.handlers.set(name, list.filter(entry => entry !== handler));
  }

  emit(name, ...args) {
    for (const handler of [...(this.handlers.get(name) ?? [])]) handler(...args);
  }

  count(name) {
    return (this.handlers.get(name) ?? []).length;
  }
}

function downloadItem({ origin = APP_ORIGIN, filename = "probe-save.sav" } = {}) {
  const calls = [];
  return {
    calls,
    getInitiatorOrigin: () => origin,
    getFilename: () => filename,
    getMimeType: () => "application/octet-stream",
    getTotalBytes: () => 64,
    setSavePath: path => calls.push(path),
  };
}

function event() {
  return {
    prevented: false,
    preventDefault() {
      this.prevented = true;
    },
  };
}

test("sanitizeDefaultName takes the basename and strips directory separators", () => {
  assert.equal(sanitizeDefaultName("../../evil"), "evil.sav");
  assert.equal(sanitizeDefaultName("folder\\nested\\game.nes"), "game.sav");
  assert.equal(sanitizeDefaultName("game.nes"), "game.sav");
  assert.equal(sanitizeDefaultName("game.sav"), "game.sav");
});

test("sanitizeDefaultName strips control characters and trims", () => {
  assert.equal(sanitizeDefaultName("ga\u0000me\u001f.nes"), "game.sav");
  assert.equal(sanitizeDefaultName("  game.nes  "), "game.sav");
});

test("sanitizeDefaultName strips colons and drive-letter prefixes", () => {
  assert.equal(sanitizeDefaultName("C:evil"), "evil.sav");
  assert.equal(sanitizeDefaultName("C:\\evil"), "evil.sav");
  assert.equal(sanitizeDefaultName("a:b.sav"), "b.sav");
  assert.equal(sanitizeDefaultName("game:name.nes"), "gamename.sav");
});

test("sanitizeDefaultName strips leading dots", () => {
  assert.equal(sanitizeDefaultName("..evil.nes"), "evil.sav");
  assert.equal(sanitizeDefaultName("...evil"), DEFAULT_NAME);
});

test("sanitizeDefaultName caps the stem at 120 characters", () => {
  const long = `${"a".repeat(200)}.nes`;
  const safe = sanitizeDefaultName(long);
  assert.equal(safe, `${"a".repeat(120)}.sav`);
  assert.ok(safe.length <= 124);
});

test("sanitizeDefaultName falls back to the default for an empty or dot-only value", () => {
  for (const value of [null, undefined, "", "   ", "/", "\\", ".", ".sav"]) {
    assert.equal(sanitizeDefaultName(value), DEFAULT_NAME, JSON.stringify(value));
  }
});

test("defaultChooseSavePath passes the sanitized default and returns the chosen path", () => {
  const calls = [];
  const dialog = {
    showSaveDialogSync: (win, options) => {
      calls.push({ win, options });
      return "/tmp/chosen.sav";
    },
  };
  const item = downloadItem({ filename: "../../probe-save.sav" });
  const win = {};
  const path = defaultChooseSavePath({ dialog, win, item });
  assert.equal(path, "/tmp/chosen.sav");
  assert.equal(calls.length, 1);
  assert.equal(calls[0].win, win);
  assert.equal(calls[0].options.title, "Export save");
  assert.equal(calls[0].options.defaultPath, "probe-save.sav");
  assert.deepEqual(calls[0].options.filters, [{ name: "Save files", extensions: ["sav"] }]);
});

test("defaultChooseSavePath normalizes the empty string cancel to null", () => {
  const dialog = { showSaveDialogSync: () => "" };
  const item = downloadItem();
  assert.equal(defaultChooseSavePath({ dialog, win: {}, item }), null);
});

test("attachDownloads registers one will-download handler and its disposer removes it", () => {
  const ses = new FakeSession();
  const win = { webContents: {} };
  const dispose = attachDownloads(ses, { win, chooseSavePath: () => "/tmp/x.sav", dialog: {} });
  assert.equal(ses.count("will-download"), 1);
  dispose();
  assert.equal(ses.count("will-download"), 0);
});

test("attachDownloads denies a download from a different webContents", () => {
  const ses = new FakeSession();
  const win = { webContents: {} };
  let chosen = 0;
  attachDownloads(ses, { win, chooseSavePath: () => { chosen += 1; return "/tmp/x.sav"; }, dialog: {} });
  const item = downloadItem();
  const ev = event();
  ses.emit("will-download", ev, item, { other: true });
  assert.equal(chosen, 0);
  assert.equal(ev.prevented, true, "a foreign webContents is denied, not silently ignored");
  assert.deepEqual(item.calls, []);
});

test("attachDownloads cancels a non-app initiator without choosing a path", () => {
  const ses = new FakeSession();
  const win = { webContents: {} };
  let chosen = 0;
  attachDownloads(ses, { win, chooseSavePath: () => { chosen += 1; return "/tmp/x.sav"; }, dialog: {} });
  const item = downloadItem({ origin: "https://evil.example" });
  const ev = event();
  ses.emit("will-download", ev, item, win.webContents);
  assert.equal(chosen, 0);
  assert.equal(ev.prevented, true);
  assert.deepEqual(item.calls, []);
});

test("attachDownloads sets the chosen path synchronously", () => {
  const ses = new FakeSession();
  const win = { webContents: {} };
  const chosen = [];
  attachDownloads(ses, {
    win,
    chooseSavePath: ({ item }) => { chosen.push(item); return "/tmp/x.sav"; },
    dialog: {},
  });
  const item = downloadItem();
  const ev = event();
  ses.emit("will-download", ev, item, win.webContents);
  assert.equal(chosen.length, 1);
  assert.equal(chosen[0], item);
  assert.equal(ev.prevented, false);
  assert.deepEqual(item.calls, ["/tmp/x.sav"]);
});

test("attachDownloads cancels on a null path and never sets a path", () => {
  const ses = new FakeSession();
  const win = { webContents: {} };
  attachDownloads(ses, { win, chooseSavePath: () => null, dialog: {} });
  const item = downloadItem();
  const ev = event();
  ses.emit("will-download", ev, item, win.webContents);
  assert.equal(ev.prevented, true);
  assert.deepEqual(item.calls, []);
});

test("attachDownloads cancels when the save dialog throws", () => {
  const ses = new FakeSession();
  const win = { webContents: {} };
  attachDownloads(ses, {
    win,
    chooseSavePath: () => { throw new Error("dialog failed"); },
    dialog: {},
  });
  const item = downloadItem();
  const ev = event();
  assert.doesNotThrow(() => ses.emit("will-download", ev, item, win.webContents));
  assert.equal(ev.prevented, true);
  assert.deepEqual(item.calls, []);
});

test("attachDownloads cancels when setSavePath throws", () => {
  const ses = new FakeSession();
  const win = { webContents: {} };
  attachDownloads(ses, { win, chooseSavePath: () => "/tmp/x.sav", dialog: {} });
  const item = downloadItem();
  item.setSavePath = () => { throw new Error("bad path"); };
  const ev = event();
  assert.doesNotThrow(() => ses.emit("will-download", ev, item, win.webContents));
  assert.equal(ev.prevented, true);
});

test("attachDownloads defaults the dialog from Electron only when called in production", () => {
  // The default argument is not evaluated when a dialog is supplied, so plain
  // Node (where require("electron") is a path string) never touches it.
  const ses = new FakeSession();
  const win = { webContents: {} };
  const dispose = attachDownloads(ses, { win, chooseSavePath: () => "/tmp/x.sav", dialog: {} });
  assert.equal(typeof dispose, "function");
});

test("game screenshots use unique PNG names inside Pictures/FuturoPlayer", async t => {
  const pictures = await mkdtemp(join(tmpdir(), "futuro-capture-"));
  t.after(() => rm(pictures, { recursive: true, force: true }));
  const png = Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==", "base64");
  assert.equal(await saveScreenshot(pictures, new Uint8Array(24)), false);
  assert.deepEqual(await readdir(pictures), []);
  assert.deepEqual(await Promise.all([saveScreenshot(pictures, png), saveScreenshot(pictures, png)]), [true, true]);
  const directory = join(pictures, "FuturoPlayer");
  const names = await readdir(directory);
  assert.equal(names.length, 2);
  for (const name of names) {
    assert.match(name, /^FuturoPlayer .*\.png$/);
    assert.deepEqual(await readFile(join(directory, name)), png);
  }
});
