// SPDX-License-Identifier: Apache-2.0
// The lifecycle state machine: shouldHold, the one-shot close hold, the
// window-all-closed quit and the game-loaded tracker. Fake windows, ipc and app
// are passed in, so this table never imports Electron.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  HOLD_MS,
  shouldHold,
  createGameLoadedTracker,
  attachLifecycle,
  attachWindowAllClosed,
} = require("../../electron/lifecycle.cjs");

const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

class FakeWindow {
  constructor() {
    this.handlers = new Map();
    this.mainFrame = { url: "app://libfuturo/index.html" };
    this.sent = [];
    this.closeCalls = 0;
    this.destroyed = false;
    this.webContents = {
      mainFrame: this.mainFrame,
      send: channel => this.sent.push(channel),
    };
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

  isDestroyed() {
    return this.destroyed;
  }

  close() {
    this.closeCalls += 1;
  }
}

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
}

class FakeApp {
  constructor() {
    this.handlers = new Map();
    this.quitCalls = 0;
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

  quit() {
    this.quitCalls += 1;
  }
}

function closeEvent() {
  return {
    prevented: false,
    preventDefault() {
      this.prevented = true;
    },
  };
}

test("HOLD_MS sits above the 250 ms final-copy window and inside 600-800", () => {
  assert.equal(HOLD_MS, 700);
  assert.ok(HOLD_MS >= 600 && HOLD_MS <= 800);
  assert.ok(HOLD_MS > 250);
});

test("shouldHold holds only when loaded, unflushed and not already holding", () => {
  const cases = [
    [{ loaded: true, flushed: false, holding: false }, true],
    [{ loaded: false, flushed: false, holding: false }, false],
    [{ loaded: true, flushed: true, holding: false }, false],
    [{ loaded: true, flushed: false, holding: true }, false],
    [{ loaded: true, flushed: true, holding: true }, false],
    [{ loaded: false, flushed: true, holding: true }, false],
    [{ loaded: false, flushed: false, holding: true }, false],
    [{ loaded: false, flushed: true, holding: false }, false],
  ];
  for (const [input, expected] of cases) {
    assert.equal(shouldHold(input), expected, JSON.stringify(input));
  }
});

test("the first close on a loaded, unflushed window is prevented and flushes", async () => {
  const win = new FakeWindow();
  const dispose = attachLifecycle(win, { isGameLoaded: () => true, holdMs: 5 });
  const event = closeEvent();
  win.emit("close", event);
  assert.equal(event.prevented, true);
  assert.deepEqual(win.sent, ["lf:pagehide"]);
  await delay(20);
  assert.equal(win.closeCalls, 1);
  dispose();
});

test("a send throw still releases the hold and closes the window", async () => {
  const win = new FakeWindow();
  win.webContents.send = () => {
    throw new Error("webContents destroyed");
  };
  const dispose = attachLifecycle(win, { isGameLoaded: () => true, holdMs: 5 });
  const event = closeEvent();
  assert.doesNotThrow(() => win.emit("close", event));
  assert.equal(event.prevented, true, "the close is still held");
  await delay(20);
  assert.equal(win.closeCalls, 1, "the armed timer releases the hold and closes");
  // A later close is allowed: holding was cleared by the timer.
  const after = closeEvent();
  win.emit("close", after);
  assert.equal(after.prevented, false);
  dispose();
});

test("a second close during the hold is prevented and does not re-enter", async () => {
  const win = new FakeWindow();
  const dispose = attachLifecycle(win, { isGameLoaded: () => true, holdMs: 30 });
  win.emit("close", closeEvent());
  const second = closeEvent();
  win.emit("close", second);
  assert.equal(second.prevented, true);
  assert.deepEqual(win.sent, ["lf:pagehide"]);
  await delay(45);
  assert.equal(win.closeCalls, 1);
  dispose();
});

test("a close with no loaded game is allowed with no pagehide or timer", async () => {
  const win = new FakeWindow();
  const dispose = attachLifecycle(win, { isGameLoaded: () => false, holdMs: 5 });
  const event = closeEvent();
  win.emit("close", event);
  assert.equal(event.prevented, false);
  assert.deepEqual(win.sent, []);
  await delay(15);
  assert.equal(win.closeCalls, 0);
  dispose();
});

test("a close after the flush has run is allowed with no second pagehide", async () => {
  const win = new FakeWindow();
  const dispose = attachLifecycle(win, { isGameLoaded: () => true, holdMs: 5 });
  win.emit("close", closeEvent());
  await delay(20);
  const after = closeEvent();
  win.emit("close", after);
  assert.equal(after.prevented, false);
  assert.equal(win.sent.length, 1);
  dispose();
});

test("the disposer clears the timer and removes the close listener", async () => {
  const win = new FakeWindow();
  const dispose = attachLifecycle(win, { isGameLoaded: () => true, holdMs: 30 });
  win.emit("close", closeEvent());
  dispose();
  await delay(45);
  assert.equal(win.closeCalls, 0);
  const after = closeEvent();
  win.emit("close", after);
  assert.equal(after.prevented, false);
});

test("attachWindowAllClosed calls quit once and its disposer removes it", () => {
  const app = new FakeApp();
  let quits = 0;
  const dispose = attachWindowAllClosed(app, { quit: () => { quits += 1; } });
  app.emit("window-all-closed");
  assert.equal(quits, 1);
  dispose();
  app.emit("window-all-closed");
  assert.equal(quits, 1);
});

test("attachWindowAllClosed defaults to app.quit", () => {
  const app = new FakeApp();
  const dispose = attachWindowAllClosed(app);
  app.emit("window-all-closed");
  assert.equal(app.quitCalls, 1);
  dispose();
});

test("createGameLoadedTracker accepts only an authorized strict true payload", () => {
  const win = new FakeWindow();
  const ipc = new FakeIpc();
  const tracker = createGameLoadedTracker({ win, ipc });
  const authorized = { sender: win.webContents, senderFrame: win.mainFrame };
  assert.equal(tracker.isGameLoaded(), false);

  ipc.emit("lf:game-loaded", { sender: {}, senderFrame: {} }, { loaded: true });
  assert.equal(tracker.isGameLoaded(), false, "an unauthorized sender is ignored");
  ipc.emit(
    "lf:game-loaded",
    { sender: win.webContents, senderFrame: { url: "app://libfuturo/index.html" } },
    { loaded: true },
  );
  assert.equal(tracker.isGameLoaded(), false, "a non-main frame is ignored");
  ipc.emit("lf:game-loaded", authorized, { loaded: "true" });
  assert.equal(tracker.isGameLoaded(), false, "only a strict boolean is accepted");
  ipc.emit("lf:game-loaded", authorized, { loaded: true });
  assert.equal(tracker.isGameLoaded(), true);
  ipc.emit("lf:game-loaded", authorized, { loaded: false });
  assert.equal(tracker.isGameLoaded(), false);

  tracker.dispose();
  ipc.emit("lf:game-loaded", authorized, { loaded: true });
  assert.equal(tracker.isGameLoaded(), false, "the disposer removes the listener");
});

test("electron/lifecycle.cjs contains no forced-exit call", () => {
  const source = fs.readFileSync(new URL("../../electron/lifecycle.cjs", import.meta.url), "utf8");
  assert.equal(/app\.exit\s*\(/.test(source), false);
});

test("the preload counts paused and suspended statuses as a loaded game", () => {
  // The close hold depends on the page reporting a loaded game. The page's
  // loaded states are playing, paused and suspended; a hidden harness window
  // can be suspended ("Paused while you are away."), so a predicate that only
  // accepts "Playing" skips the hold and drops the save flush (30-03).
  const source = fs.readFileSync(new URL("../../electron/preload.cjs", import.meta.url), "utf8");
  assert.match(source, /GAME_LOADED_PREFIXES\s*=\s*\[/);
  assert.match(source, /"Playing"/);
  assert.match(source, /"Paused\. Select Resume"/);
  assert.match(source, /"Paused while you are away\."/);
  assert.match(source, /GAME_LOADED_PREFIXES\.some\(prefix => text\.startsWith\(prefix\)\)/);
  assert.equal(source.includes('text.startsWith("Playing")'), false);
});
