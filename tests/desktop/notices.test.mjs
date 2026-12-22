// SPDX-License-Identifier: Apache-2.0
// The notices window table: singleton, guards, title and teardown. The module
// takes the BrowserWindow constructor as an argument, so these rows never
// import Electron.
import test from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const { NOTICES_URL, NOTICES_TITLE, createNoticesOpener, resetNoticesForTest } =
  require("../../electron/notices.cjs");

class FakeWebContents {
  constructor() {
    this.handlers = new Map();
    this.windowOpenHandler = null;
    this.loadedUrls = [];
  }

  setWindowOpenHandler(handler) {
    this.windowOpenHandler = handler;
  }

  on(name, handler) {
    const list = this.handlers.get(name) ?? [];
    list.push(handler);
    this.handlers.set(name, list);
  }

  emit(name, ...args) {
    for (const handler of [...(this.handlers.get(name) ?? [])]) handler(...args);
  }

  loadURL(url) {
    this.loadedUrls.push(url);
    return FakeWindow.loadRejects ? Promise.reject(FakeWindow.loadRejects) : Promise.resolve();
  }
}

class FakeWindow {
  static instances = [];

  static reset() {
    FakeWindow.instances = [];
    FakeWindow.loadRejects = null;
  }

  constructor(options) {
    this.id = FakeWindow.instances.length + 1;
    this.options = options;
    this.webContents = new FakeWebContents();
    this.handlers = new Map();
    this.shown = 0;
    this.focused = 0;
    this.titles = [];
    this.destroyed = false;
    FakeWindow.instances.push(this);
  }

  on(name, handler) {
    const list = this.handlers.get(name) ?? [];
    list.push(handler);
    this.handlers.set(name, list);
  }

  once(name, handler) {
    const wrapper = (...args) => {
      this.remove(name, wrapper);
      handler(...args);
    };
    this.on(name, wrapper);
  }

  remove(name, handler) {
    const list = this.handlers.get(name) ?? [];
    this.handlers.set(name, list.filter(entry => entry !== handler));
  }

  emit(name, ...args) {
    for (const handler of [...(this.handlers.get(name) ?? [])]) handler(...args);
  }

  show() {
    this.shown += 1;
  }

  focus() {
    this.focused += 1;
  }

  setTitle(title) {
    this.titles.push(title);
  }

  isDestroyed() {
    return this.destroyed;
  }

  loadURL(url) {
    return this.webContents.loadURL(url);
  }

  close() {
    this.destroyed = true;
    this.emit("closed");
  }
}

test("createNoticesOpener creates one sandboxed, preload-less window", () => {
  FakeWindow.reset();
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow });
  const win = opener.open();
  assert.equal(FakeWindow.instances.length, 1);
  assert.equal(win.options.width, 900);
  assert.equal(win.options.height, 700);
  assert.equal(win.options.show, false);
  assert.equal(win.options.title, NOTICES_TITLE);
  assert.deepEqual(win.options.webPreferences, {
    sandbox: true,
    contextIsolation: true,
    nodeIntegration: false,
    webSecurity: true,
    webviewTag: false,
  });
  assert.equal(Object.prototype.hasOwnProperty.call(win.options.webPreferences, "preload"), false);
  assert.deepEqual(win.webContents.loadedUrls, [NOTICES_URL]);
});

test("a rejected loadURL is contained, not an unhandled rejection", async () => {
  FakeWindow.reset();
  FakeWindow.loadRejects = new Error("document load failed");
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow, show: false });
  const win = opener.open();
  assert.equal(opener.getWindow(), win);
  assert.deepEqual(win.webContents.loadedUrls, [NOTICES_URL]);
  // Let the rejection settle; the module must have attached a catch.
  await new Promise(resolve => setTimeout(resolve, 0));
});

test("a second open reuses the window and only focuses when show is false", () => {
  FakeWindow.reset();
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow, show: false });
  const first = opener.open();
  const second = opener.open();
  assert.equal(first, second);
  assert.equal(FakeWindow.instances.length, 1);
  assert.equal(first.shown, 0);
  assert.equal(first.focused, 1);
  assert.equal(opener.getWindow(), first);
});

test("a show opener shows on ready-to-show and on a second open", () => {
  FakeWindow.reset();
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow });
  const win = opener.open();
  assert.equal(win.shown, 0);
  win.emit("ready-to-show");
  assert.equal(win.shown, 1);
  opener.open();
  assert.equal(win.shown, 2);
  assert.equal(win.focused, 1);
});

test("the notices window denies window.open and guards will-navigate and will-redirect", () => {
  FakeWindow.reset();
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow });
  const win = opener.open();
  assert.equal(typeof win.webContents.windowOpenHandler, "function");
  assert.deepEqual(win.webContents.windowOpenHandler(), { action: "deny" });

  const prevented = [];
  const event = url => ({ url, preventDefault: () => prevented.push(url) });
  win.webContents.emit("will-navigate", event(NOTICES_URL));
  assert.deepEqual(prevented, []);
  win.webContents.emit("will-navigate", event("app://libfuturo/index.html"));
  win.webContents.emit("will-navigate", event("https://example.com/"));
  assert.deepEqual(prevented, ["app://libfuturo/index.html", "https://example.com/"]);

  // A redirect to any other document is prevented by the same predicate.
  win.webContents.emit("will-redirect", event(NOTICES_URL));
  win.webContents.emit("will-redirect", event("https://example.com/redirected"));
  assert.deepEqual(prevented, [
    "app://libfuturo/index.html",
    "https://example.com/",
    "https://example.com/redirected",
  ]);

  // The legacy (event, url) signature is still honoured.
  win.webContents.emit("will-navigate", { preventDefault: () => prevented.push("legacy") }, "https://example.org/");
  assert.deepEqual(prevented, [
    "app://libfuturo/index.html",
    "https://example.com/",
    "https://example.com/redirected",
    "legacy",
  ]);
});

test("did-finish-load sets the notices title", () => {
  FakeWindow.reset();
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow });
  const win = opener.open();
  win.webContents.emit("did-finish-load");
  assert.deepEqual(win.titles, [NOTICES_TITLE]);
});

test("closed clears the singleton and a later open constructs a new window", () => {
  FakeWindow.reset();
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow });
  const first = opener.open();
  first.close();
  assert.equal(opener.getWindow(), null);
  const second = opener.open();
  assert.notEqual(second, first);
  assert.equal(FakeWindow.instances.length, 2);
});

test("resetNoticesForTest closes the window and clears the opener", () => {
  FakeWindow.reset();
  const opener = createNoticesOpener({ BrowserWindow: FakeWindow });
  const win = opener.open();
  resetNoticesForTest(opener);
  assert.equal(win.destroyed, true);
  assert.equal(opener.getWindow(), null);
  resetNoticesForTest(opener); // idempotent when there is no window
});
