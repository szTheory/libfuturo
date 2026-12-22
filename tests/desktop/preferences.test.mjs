// SPDX-License-Identifier: Apache-2.0
// The display-preferences table: JSON shape, malformed reads, the atomic write
// and the IPC sender gate. A temp directory and fake ipc/window objects are
// passed in, so this table never imports Electron.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  PREFS_FILE_NAME,
  DEFAULT_PREFERENCES,
  normalizePreferences,
  readDisplayPreferences,
  writeDisplayPreferences,
  attachPreferenceIpc,
} = require("../../electron/preferences.cjs");

class FakeIpc {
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

class FakeContents {
  constructor() {
    this.mainFrame = { url: "app://libfuturo/index.html" };
    this.handlers = new Map();
    this.sent = [];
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

  send(channel, payload) {
    this.sent.push({ channel, payload });
  }

  count(name) {
    return (this.handlers.get(name) ?? []).length;
  }
}

class FakeWindow {
  constructor() {
    this.webContents = new FakeContents();
    this.destroyed = false;
  }

  isDestroyed() {
    return this.destroyed;
  }
}

function tempDir(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "libfuturo-prefs-"));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  return dir;
}

function authorizedEvent(win) {
  return { sender: win.webContents, senderFrame: win.webContents.mainFrame };
}

test("normalizePreferences returns defaults for null, non-objects and arrays", () => {
  for (const value of [null, undefined, 1, "x", true, [], [1, 2]]) {
    assert.deepEqual(normalizePreferences(value), { muted: false, sharp: false }, JSON.stringify(value));
  }
});

test("normalizePreferences accepts only strict booleans and drops extra keys", () => {
  assert.deepEqual(normalizePreferences({ muted: true, sharp: true }), { muted: true, sharp: true });
  assert.deepEqual(normalizePreferences({ muted: true, sharp: false, extra: 1 }), { muted: true, sharp: false });
  for (const value of ["true", 1, null, {}]) {
    assert.deepEqual(normalizePreferences({ muted: value, sharp: value }), { muted: false, sharp: false }, JSON.stringify(value));
  }
  assert.deepEqual(normalizePreferences({ muted: true }), { muted: true, sharp: false });
  assert.equal(DEFAULT_PREFERENCES.muted, false);
  assert.equal(DEFAULT_PREFERENCES.sharp, false);
});

test("readDisplayPreferences returns defaults for a missing file and never throws", t => {
  const dir = tempDir(t);
  assert.deepEqual(readDisplayPreferences(path.join(dir, "missing.json")), { muted: false, sharp: false });
});

test("readDisplayPreferences returns defaults for invalid JSON and a malformed shape", t => {
  const dir = tempDir(t);
  const invalid = path.join(dir, "invalid.json");
  fs.writeFileSync(invalid, "{ not json");
  assert.deepEqual(readDisplayPreferences(invalid), { muted: false, sharp: false });

  const malformed = path.join(dir, "malformed.json");
  fs.writeFileSync(malformed, JSON.stringify({ muted: "yes", sharp: 1 }));
  assert.deepEqual(readDisplayPreferences(malformed), { muted: false, sharp: false });
});

test("writeDisplayPreferences creates the parent directory and reads back unchanged", t => {
  const dir = tempDir(t);
  const file = path.join(dir, "nested", PREFS_FILE_NAME);
  const written = writeDisplayPreferences(file, { muted: true, sharp: true });
  assert.deepEqual(written, { muted: true, sharp: true });
  assert.equal(fs.existsSync(file), true);
  assert.deepEqual(JSON.parse(fs.readFileSync(file, "utf8")), { muted: true, sharp: true });
  assert.deepEqual(readDisplayPreferences(file), { muted: true, sharp: true });
  assert.equal(fs.existsSync(`${file}.tmp`), false, "the temp file is renamed away");
});

test("attachPreferenceIpc seeds current, sends at attach and on did-finish-load", t => {
  const dir = tempDir(t);
  const file = path.join(dir, PREFS_FILE_NAME);
  writeDisplayPreferences(file, { muted: true, sharp: false });
  const win = new FakeWindow();
  const ipc = new FakeIpc();
  const dispose = attachPreferenceIpc({ ipc, win, file });

  assert.deepEqual(win.webContents.sent, [{ channel: "lf:prefs", payload: { muted: true, sharp: false } }]);
  win.webContents.emit("did-finish-load");
  assert.equal(win.webContents.sent.length, 2);
  assert.deepEqual(win.webContents.sent[1].payload, { muted: true, sharp: false });

  dispose();
  assert.equal(ipc.count("lf:prefs-change"), 0);
  assert.equal(win.webContents.count("did-finish-load"), 0);
});

test("attachPreferenceIpc ignores an unauthorized sender or frame", t => {
  const dir = tempDir(t);
  const file = path.join(dir, PREFS_FILE_NAME);
  const win = new FakeWindow();
  const ipc = new FakeIpc();
  attachPreferenceIpc({ ipc, win, file });

  ipc.emit("lf:prefs-change", { sender: {}, senderFrame: {} }, { muted: true, sharp: true });
  assert.equal(fs.existsSync(file), false, "an unauthorized sender writes nothing");

  ipc.emit("lf:prefs-change", {
    sender: win.webContents,
    senderFrame: { url: "https://evil.example/" },
  }, { muted: true, sharp: true });
  assert.equal(fs.existsSync(file), false, "a non-app frame writes nothing");
});

test("attachPreferenceIpc writes only on a genuine transition", t => {
  const dir = tempDir(t);
  const file = path.join(dir, PREFS_FILE_NAME);
  const win = new FakeWindow();
  const ipc = new FakeIpc();
  const observed = [];
  attachPreferenceIpc({ ipc, win, file, onPreferences: next => observed.push(next) });
  const event = authorizedEvent(win);

  // The initial page-default report equals the seeded current: no write.
  ipc.emit("lf:prefs-change", event, { muted: false, sharp: false });
  assert.equal(fs.existsSync(file), false);
  assert.deepEqual(observed, [{ muted: false, sharp: false }]);

  ipc.emit("lf:prefs-change", event, { muted: true, sharp: false });
  assert.deepEqual(JSON.parse(fs.readFileSync(file, "utf8")), { muted: true, sharp: false });

  // A repeated same-value report writes nothing more.
  const before = fs.statSync(file).mtimeMs;
  ipc.emit("lf:prefs-change", event, { muted: true, sharp: false });
  assert.equal(fs.statSync(file).mtimeMs, before);

  ipc.emit("lf:prefs-change", event, { muted: true, sharp: true });
  assert.deepEqual(JSON.parse(fs.readFileSync(file, "utf8")), { muted: true, sharp: true });
});

test("a malformed file is not rewritten by the initial default report", t => {
  const dir = tempDir(t);
  const file = path.join(dir, PREFS_FILE_NAME);
  const malformed = `{ "muted": "yes", "sharp": 1 }\n`;
  fs.writeFileSync(file, malformed);
  const win = new FakeWindow();
  const ipc = new FakeIpc();
  attachPreferenceIpc({ ipc, win, file });

  ipc.emit("lf:prefs-change", authorizedEvent(win), { muted: false, sharp: false });
  assert.equal(fs.readFileSync(file, "utf8"), malformed, "the malformed file is untouched");
});

test("attachPreferenceIpc does not crash when the write fails", t => {
  const dir = tempDir(t);
  // A regular file where the parent directory should be makes mkdirSync throw.
  const blocker = path.join(dir, "blocker");
  fs.writeFileSync(blocker, "not a directory");
  const file = path.join(blocker, PREFS_FILE_NAME);
  const win = new FakeWindow();
  const ipc = new FakeIpc();
  attachPreferenceIpc({ ipc, win, file });
  const event = authorizedEvent(win);

  assert.doesNotThrow(() => {
    ipc.emit("lf:prefs-change", event, { muted: true, sharp: false });
  }, "a failed write must not escape the IPC handler");
  // current was not advanced, so the same report retries the write; still safe.
  assert.doesNotThrow(() => {
    ipc.emit("lf:prefs-change", event, { muted: true, sharp: false });
  });
  assert.equal(fs.existsSync(file), false);
});

test("attachPreferenceIpc's disposer removes every listener", t => {
  const dir = tempDir(t);
  const file = path.join(dir, PREFS_FILE_NAME);
  const win = new FakeWindow();
  const ipc = new FakeIpc();
  const dispose = attachPreferenceIpc({ ipc, win, file });
  assert.equal(ipc.count("lf:prefs-change"), 1);
  assert.equal(win.webContents.count("did-finish-load"), 1);
  dispose();
  assert.equal(ipc.count("lf:prefs-change"), 0);
  assert.equal(win.webContents.count("did-finish-load"), 0);
});
