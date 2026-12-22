// SPDX-License-Identifier: Apache-2.0
// Fullscreen state-owner table. The implementation lands in the tracer task, so
// this table locks it rather than driving a strict RED-first cycle; the gate's
// window-fullscreen/menu-sync assertions prove the real built-instance path.
import test from "node:test";
import assert from "node:assert/strict";
import { EventEmitter } from "node:events";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  isAppFrame,
  attachFullscreen,
  STATE_CHANNEL,
  TOGGLE_CHANNEL,
  ESCAPE_CHANNEL,
} = require("../../electron/fullscreen.cjs");
const { createFullscreenItem, FULLSCREEN_ITEM_ID } = require("../../electron/menu.cjs");

function fakeWin() {
  const win = new EventEmitter();
  win.webContents = new EventEmitter();
  win.webContents.mainFrame = APP_FRAME;
  win.sent = [];
  win.webContents.send = (channel, payload) => {
    win.sent.push({ channel, payload });
  };
  win.fullScreen = false;
  win.setFullScreenCalls = [];
  win.menuBarVisibility = [];
  win.isFullScreen = () => win.fullScreen;
  win.setFullScreen = value => {
    win.setFullScreenCalls.push(value);
    win.fullScreen = value;
  };
  win.setMenuBarVisibility = value => {
    win.menuBarVisibility.push(value);
  };
  win.destroyed = false;
  win.isDestroyed = () => win.destroyed;
  win.webContents.destroyed = false;
  win.webContents.isDestroyed = () => win.webContents.destroyed;
  return win;
}

function fakeIpc() {
  const listeners = new Map();
  return {
    on(channel, fn) {
      if (!listeners.has(channel)) listeners.set(channel, []);
      listeners.get(channel).push(fn);
    },
    removeListener(channel, fn) {
      const list = listeners.get(channel) ?? [];
      listeners.set(channel, list.filter(entry => entry !== fn));
    },
    emit(channel, ...args) {
      for (const fn of [...(listeners.get(channel) ?? [])]) fn(...args);
    },
    count(channel) {
      return (listeners.get(channel) ?? []).length;
    },
  };
}

const APP_FRAME = { url: "app://libfuturo/index.html" };

test("isAppFrame accepts only app://libfuturo/ URLs", () => {
  assert.equal(isAppFrame({ url: "app://libfuturo/index.html" }), true);
  assert.equal(isAppFrame({ url: "app://libfuturo/core-worker.mjs" }), true);
  assert.equal(isAppFrame({ url: "https://example.com/" }), false);
  assert.equal(isAppFrame({ url: "app://other/index.html" }), false);
  assert.equal(isAppFrame({ url: "app://libfuturo.evil/index.html" }), false);
  assert.equal(isAppFrame({ url: null }), false);
  assert.equal(isAppFrame({ url: 42 }), false);
  assert.equal(isAppFrame(null), false);
});

test("enter-full-screen marks the built item checked, sends true and notifies", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const item = { id: FULLSCREEN_ITEM_ID, type: "checkbox", checked: false };
  const states = [];
  attachFullscreen(win, { menuItem: item, ipc, platform: "darwin", onState: value => states.push(value) });

  win.fullScreen = true;
  win.emit("enter-full-screen");

  assert.equal(item.checked, true);
  assert.deepEqual(win.sent.at(-1), { channel: STATE_CHANNEL, payload: true });
  assert.deepEqual(states, [true]);
});

test("leave-full-screen clears the built item, sends false and notifies", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const item = { id: FULLSCREEN_ITEM_ID, type: "checkbox", checked: true };
  const states = [];
  attachFullscreen(win, { menuItem: item, ipc, platform: "darwin", onState: value => states.push(value) });

  win.fullScreen = false;
  win.emit("leave-full-screen");

  assert.equal(item.checked, false);
  assert.deepEqual(win.sent.at(-1), { channel: STATE_CHANNEL, payload: false });
  assert.deepEqual(states, [false]);
});

test("the passed menuItem is the object whose checked changes", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const item = { id: FULLSCREEN_ITEM_ID, type: "checkbox", checked: false };
  attachFullscreen(win, { menuItem: item, ipc, platform: "darwin" });

  win.fullScreen = true;
  win.emit("enter-full-screen");

  assert.equal(item.checked, true);
  assert.equal(win.sent.at(-1).payload, true);
});

test("createFullscreenItem builds the platform checkbox and toggles native state", () => {
  const win = fakeWin();
  const item = createFullscreenItem({ win, platform: "darwin" });

  assert.equal(item.id, FULLSCREEN_ITEM_ID);
  assert.equal(item.label, "Full Screen");
  assert.equal(item.type, "checkbox");
  assert.equal(item.accelerator, "Control+Command+F");

  item.click();
  assert.deepEqual(win.setFullScreenCalls, [true]);
  assert.equal(win.fullScreen, true);

  item.click();
  assert.deepEqual(win.setFullScreenCalls, [true, false]);
  assert.equal(win.fullScreen, false);
});

test("createFullscreenItem uses F11 off macOS", () => {
  const win = fakeWin();
  assert.equal(createFullscreenItem({ win, platform: "win32" }).accelerator, "F11");
  assert.equal(createFullscreenItem({ win, platform: "linux" }).accelerator, "F11");
});

test("createFullscreenItem's click never writes checked", () => {
  const win = fakeWin();
  const item = createFullscreenItem({ win, platform: "darwin" });
  assert.equal(Object.prototype.hasOwnProperty.call(item, "checked"), false);

  item.click();
  assert.equal(Object.prototype.hasOwnProperty.call(item, "checked"), false);
});

test("non-darwin enter hides the menu bar and leave shows it", () => {
  const win = fakeWin();
  attachFullscreen(win, { ipc: fakeIpc(), platform: "win32" });

  win.fullScreen = true;
  win.emit("enter-full-screen");
  win.fullScreen = false;
  win.emit("leave-full-screen");

  assert.deepEqual(win.menuBarVisibility, [false, true]);
});

test("darwin never touches the menu bar", () => {
  const win = fakeWin();
  attachFullscreen(win, { ipc: fakeIpc(), platform: "darwin" });

  win.emit("enter-full-screen");
  win.emit("leave-full-screen");

  assert.deepEqual(win.menuBarVisibility, []);
});

test("did-finish-load re-sends the current fullscreen state", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const item = { id: FULLSCREEN_ITEM_ID, type: "checkbox", checked: false };
  attachFullscreen(win, { menuItem: item, ipc, platform: "darwin" });

  win.fullScreen = true;
  win.webContents.emit("did-finish-load");

  assert.equal(item.checked, true);
  assert.deepEqual(win.sent.at(-1), { channel: STATE_CHANNEL, payload: true });
});

test("the toggle handler drives setFullScreen only for this window's main app frame", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  attachFullscreen(win, { ipc, platform: "darwin" });

  ipc.emit(TOGGLE_CHANNEL, { sender: win.webContents, senderFrame: APP_FRAME });
  assert.deepEqual(win.setFullScreenCalls, [true]);

  // Foreign origin.
  ipc.emit(TOGGLE_CHANNEL, { sender: win.webContents, senderFrame: { url: "https://example.com/" } });
  assert.deepEqual(win.setFullScreenCalls, [true]);

  // Another window's app-origin main frame.
  const other = fakeWin();
  ipc.emit(TOGGLE_CHANNEL, { sender: other.webContents, senderFrame: APP_FRAME });
  assert.deepEqual(win.setFullScreenCalls, [true]);

  // An app-origin subframe of this window is not the main frame.
  ipc.emit(TOGGLE_CHANNEL, { sender: win.webContents, senderFrame: { url: "app://libfuturo/frame.html" } });
  assert.deepEqual(win.setFullScreenCalls, [true]);
});

test("the escape handler exits only this window's main app frame while fullscreen", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  attachFullscreen(win, { ipc, platform: "darwin" });

  // Not fullscreen: nothing happens.
  ipc.emit(ESCAPE_CHANNEL, { sender: win.webContents, senderFrame: APP_FRAME });
  assert.deepEqual(win.setFullScreenCalls, []);

  // Foreign frame while fullscreen: nothing happens.
  win.fullScreen = true;
  ipc.emit(ESCAPE_CHANNEL, { sender: win.webContents, senderFrame: { url: "https://example.com/" } });
  assert.deepEqual(win.setFullScreenCalls, []);

  // Another window's main frame while fullscreen: nothing happens.
  const other = fakeWin();
  ipc.emit(ESCAPE_CHANNEL, { sender: other.webContents, senderFrame: APP_FRAME });
  assert.deepEqual(win.setFullScreenCalls, []);

  // App main frame while fullscreen: exit.
  ipc.emit(ESCAPE_CHANNEL, { sender: win.webContents, senderFrame: APP_FRAME });
  assert.deepEqual(win.setFullScreenCalls, [false]);
});

test("sync does not throw or send on a destroyed webContents", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const item = { id: FULLSCREEN_ITEM_ID, type: "checkbox", checked: false };
  attachFullscreen(win, { menuItem: item, ipc, platform: "win32" });

  win.fullScreen = true;
  win.webContents.destroyed = true;
  assert.doesNotThrow(() => win.emit("enter-full-screen"));
  assert.deepEqual(win.sent, []);
  assert.deepEqual(win.menuBarVisibility, []);
  // The menu state is still derived before the send is skipped.
  assert.equal(item.checked, true);
});

test("sync returns early on a destroyed window", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const item = { id: FULLSCREEN_ITEM_ID, type: "checkbox", checked: false };
  attachFullscreen(win, { menuItem: item, ipc, platform: "darwin" });

  win.destroyed = true;
  assert.doesNotThrow(() => win.emit("enter-full-screen"));
  assert.deepEqual(win.sent, []);
  assert.equal(item.checked, false);
});

test("the disposer removes the window, webContents and ipc listeners", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const dispose = attachFullscreen(win, { ipc, platform: "darwin" });

  assert.equal(win.listenerCount("enter-full-screen"), 1);
  assert.equal(win.listenerCount("leave-full-screen"), 1);
  assert.equal(win.webContents.listenerCount("did-finish-load"), 1);
  assert.equal(ipc.count(TOGGLE_CHANNEL), 1);
  assert.equal(ipc.count(ESCAPE_CHANNEL), 1);

  dispose();

  assert.equal(win.listenerCount("enter-full-screen"), 0);
  assert.equal(win.listenerCount("leave-full-screen"), 0);
  assert.equal(win.webContents.listenerCount("did-finish-load"), 0);
  assert.equal(ipc.count(TOGGLE_CHANNEL), 0);
  assert.equal(ipc.count(ESCAPE_CHANNEL), 0);
});
