// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import { EventEmitter } from "node:events";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  isExternalHttp,
  permissionAllowed,
  installPermissionGuards,
  installGuards,
  installTitleHandler,
  reloadPlayer,
} = require("../../electron/window.cjs");

function fakeSession() {
  const handlers = {};
  return {
    handlers,
    setPermissionRequestHandler(fn) { handlers.request = fn; },
    setPermissionCheckHandler(fn) { handlers.check = fn; },
    setDevicePermissionHandler(fn) { handlers.device = fn; },
    setDisplayMediaRequestHandler(fn) { handlers.displayMedia = fn; },
  };
}

function fakeIpc() {
  const listeners = new Map();
  return {
    listeners,
    on(channel, fn) {
      if (!listeners.has(channel)) listeners.set(channel, []);
      listeners.get(channel).push(fn);
    },
    removeListener(channel, fn) {
      const list = listeners.get(channel) ?? [];
      listeners.set(channel, list.filter(entry => entry !== fn));
    },
    emit(channel, ...args) {
      for (const fn of listeners.get(channel) ?? []) fn(...args);
    },
    count(channel) {
      return (listeners.get(channel) ?? []).length;
    },
  };
}

function fakeWin({ destroyed = false } = {}) {
  const webContents = { mainFrame: { url: "app://libfuturo/index.html" } };
  return {
    webContents,
    destroyed,
    title: null,
    setTitleCalls: 0,
    isDestroyed() {
      return this.destroyed;
    },
    setTitle(title) {
      this.title = title;
      this.setTitleCalls += 1;
    },
  };
}

function titleEvent(win, { sender } = {}) {
  return { sender: sender ?? win.webContents, senderFrame: win.webContents.mainFrame };
}

function fakeContents() {
  const contents = new EventEmitter();
  contents.setWindowOpenHandler = fn => {
    contents.windowOpenHandler = fn;
  };
  return contents;
}

function navigationEvent(url) {
  return { url, prevented: 0, preventDefault() { this.prevented += 1; } };
}

test("installGuards blocks external will-navigate, will-redirect and will-frame-navigate", () => {
  const contents = fakeContents();
  const opened = [];
  installGuards({ webContents: contents }, { openExternal: url => opened.push(url) });

  const allowed = navigationEvent("app://libfuturo/index.html");
  contents.emit("will-navigate", allowed);
  assert.equal(allowed.prevented, 0);

  const nav = navigationEvent("https://example.org/nav");
  contents.emit("will-navigate", nav);
  assert.equal(nav.prevented, 1);

  const redirect = navigationEvent("https://example.org/redirect");
  contents.emit("will-redirect", redirect);
  assert.equal(redirect.prevented, 1);

  const frame = navigationEvent("https://example.org/frame");
  contents.emit("will-frame-navigate", frame);
  assert.equal(frame.prevented, 1);

  // The main frame is left to will-navigate/will-redirect so that event can
  // still observe and hand off the navigation.
  const mainFrame = { ...navigationEvent("https://example.org/main"), isMainFrame: true };
  contents.emit("will-frame-navigate", mainFrame);
  assert.equal(mainFrame.prevented, 0);

  assert.deepEqual(opened, [
    "https://example.org/nav",
    "https://example.org/redirect",
    "https://example.org/frame",
  ]);
  assert.deepEqual(contents.windowOpenHandler({ url: "https://example.com/" }), { action: "deny" });
});

test("a rejected openExternal handoff is swallowed", async () => {
  const contents = fakeContents();
  const calls = [];
  installGuards(
    { webContents: contents },
    {
      openExternal: url => {
        calls.push(url);
        return Promise.reject(new Error("no handler for the scheme"));
      },
    },
  );

  contents.emit("will-navigate", navigationEvent("https://example.org/nav"));
  contents.emit("will-redirect", navigationEvent("https://example.org/redirect"));
  // Let the rejection settle; an uncaught rejection fails the test runner.
  await new Promise(resolve => setImmediate(resolve));

  assert.deepEqual(calls, ["https://example.org/nav", "https://example.org/redirect"]);
});

test("a synchronous openExternal throw is swallowed", () => {
  const contents = fakeContents();
  installGuards(
    { webContents: contents },
    {
      openExternal: () => {
        throw new Error("boom");
      },
    },
  );

  assert.doesNotThrow(() => contents.emit("will-navigate", navigationEvent("https://example.org/nav")));
});

test("isExternalHttp accepts only credential-free http(s) URLs", () => {
  assert.equal(isExternalHttp("https://example.com"), true);
  assert.equal(isExternalHttp("http://example.com/path?q=1"), true);
  assert.equal(isExternalHttp("file:///etc/hosts"), false);
  assert.equal(isExternalHttp("javascript:alert(1)"), false);
  assert.equal(isExternalHttp("app://libfuturo/index.html"), false);
  assert.equal(isExternalHttp("https://user:pass@example.com"), false);
  assert.equal(isExternalHttp("not a url"), false);
  assert.equal(isExternalHttp(null), false);
});

test("permissionAllowed grants only fullscreen", () => {
  assert.equal(permissionAllowed("fullscreen"), true);
  assert.equal(permissionAllowed("notifications"), false);
  assert.equal(permissionAllowed("media"), false);
  assert.equal(permissionAllowed("geolocation"), false);
});

test("installPermissionGuards encodes the fullscreen-only policy on all four handlers", () => {
  const ses = fakeSession();
  installPermissionGuards(ses);

  const decide = permission => {
    let answer = null;
    ses.handlers.request({}, permission, value => { answer = value; });
    return answer;
  };
  assert.equal(decide("fullscreen"), true);
  assert.equal(decide("notifications"), false);
  assert.equal(decide("media"), false);
  assert.equal(decide("geolocation"), false);

  assert.equal(ses.handlers.check({}, "fullscreen"), true);
  assert.equal(ses.handlers.check({}, "notifications"), false);
  assert.equal(ses.handlers.device(), false);

  let display = "unset";
  ses.handlers.displayMedia({}, value => { display = value; });
  assert.equal(display, null);
});

test("installTitleHandler sets the title and notifies once for an app-frame title", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const seen = [];
  installTitleHandler(win, { ipc, onTitle: title => seen.push(title) });

  ipc.emit("lf:title", titleEvent(win), "LibFuturo NES Player");

  assert.equal(win.setTitleCalls, 1);
  assert.equal(win.title, "LibFuturo NES Player");
  assert.deepEqual(seen, ["LibFuturo NES Player"]);
});

test("installTitleHandler ignores another window, a subframe, a foreign frame, and bad titles", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  installTitleHandler(win, { ipc });

  const otherWin = fakeWin();
  ipc.emit("lf:title", titleEvent(otherWin), "LibFuturo NES Player");
  // An app-origin subframe (a different frame object) must be ignored.
  ipc.emit(
    "lf:title",
    { sender: win.webContents, senderFrame: { url: "app://libfuturo/index.html" } },
    "LibFuturo NES Player",
  );
  // The main frame at a foreign URL must be ignored.
  win.webContents.mainFrame.url = "https://example.com/";
  ipc.emit("lf:title", titleEvent(win), "LibFuturo NES Player");
  win.webContents.mainFrame.url = "app://libfuturo/index.html";
  ipc.emit("lf:title", titleEvent(win), 123);
  ipc.emit("lf:title", titleEvent(win), "");
  ipc.emit("lf:title", titleEvent(win), "a".repeat(201));

  assert.equal(win.setTitleCalls, 0);
  assert.equal(win.title, null);
});

test("the title-handler disposer removes the listener", () => {
  const win = fakeWin();
  const ipc = fakeIpc();
  const dispose = installTitleHandler(win, { ipc });
  assert.equal(ipc.count("lf:title"), 1);

  dispose();
  assert.equal(ipc.count("lf:title"), 0);

  ipc.emit("lf:title", titleEvent(win), "LibFuturo NES Player");
  assert.equal(win.setTitleCalls, 0);
});

test("a destroyed window is ignored", () => {
  const win = fakeWin({ destroyed: true });
  const ipc = fakeIpc();
  installTitleHandler(win, { ipc });
  ipc.emit("lf:title", titleEvent(win), "LibFuturo NES Player");
  assert.equal(win.setTitleCalls, 0);
});

test("reloadPlayer calls reloadIgnoringCache exactly once", () => {
  let calls = 0;
  const win = { webContents: { reloadIgnoringCache() { calls += 1; } } };
  reloadPlayer(win);
  assert.equal(calls, 1);
});
