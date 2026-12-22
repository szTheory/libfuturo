// SPDX-License-Identifier: Apache-2.0
// Unit table for the OS entry points beyond the dialog (OPEN-02, OPEN-03,
// OPEN-04). Plain Node: it requires electron/single-instance.cjs, which has no
// Electron import, so the parser, the open-file listener, the second-instance
// handler, focus and the lock are locked without launching Electron.
import test from "node:test";
import assert from "node:assert/strict";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const require = createRequire(import.meta.url);
const {
  installOpenFile,
  acquireSingleInstance,
  installSingleInstance,
  focusWindow,
  parseFileArgument,
} = require("../../electron/single-instance.cjs");

const ELECTRON_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../electron");

function fakeApp({ lockResult = true } = {}) {
  const listeners = new Map();
  return {
    lockCalls: [],
    lockResult,
    on(name, handler) {
      listeners.set(name, [...(listeners.get(name) ?? []), handler]);
    },
    removeListener(name, handler) {
      listeners.set(name, (listeners.get(name) ?? []).filter(entry => entry !== handler));
    },
    emit(name, ...args) {
      for (const handler of listeners.get(name) ?? []) handler(...args);
    },
    count(name) {
      return (listeners.get(name) ?? []).length;
    },
    requestSingleInstanceLock(data) {
      this.lockCalls.push(data);
      return this.lockResult;
    },
  };
}

function fakeWindow({ destroyed = false, minimized = false } = {}) {
  const calls = [];
  return {
    calls,
    win: {
      isDestroyed: () => destroyed,
      isMinimized: () => minimized,
      restore: () => calls.push("restore"),
      show: () => calls.push("show"),
      focus: () => calls.push("focus"),
    },
  };
}

test("the module imports no Electron and exports the OS entry points", () => {
  const source = require("node:fs").readFileSync(path.join(ELECTRON_DIR, "single-instance.cjs"), "utf8");
  assert.equal(/require\(\s*["']electron["']\s*\)/.test(source), false);
  for (const fn of [installOpenFile, acquireSingleInstance, installSingleInstance, focusWindow, parseFileArgument]) {
    assert.equal(typeof fn, "function");
  }
});

test("parseFileArgument reads the measured macOS second-instance shape", () => {
  const cwd = "/tmp/working";
  const argv = ["/Applications/Electron", "--inspect", "--allow-file-access-from-files", "/app/app.asar", "/games/input.nes"];
  assert.equal(parseFileArgument(argv, { cwd }), "/games/input.nes");
});

test("parseFileArgument reads a packaged Windows shape", () => {
  const cwd = "/tmp/working";
  const argv = ["C:/App/LibFuturo.exe", "C:/Games/input.nes"];
  const result = parseFileArgument(argv, { cwd });
  assert.equal(path.basename(result), "input.nes");
  assert.equal(path.extname(result), ".nes");
});

test("parseFileArgument skips switches, including a supported-looking decoy", () => {
  const cwd = "/tmp/working";
  assert.equal(parseFileArgument(["exe", "--gate", "--flag", "input.a78"], { cwd }), "/tmp/working/input.a78");
  // "--gate"/"--flag" have no supported extension, so the extension check alone
  // would skip them. "--decoy.nes" is a switch whose token is itself a
  // supported game name: if the token.startsWith("-") filter were removed it
  // would resolve to a supported path, so null proves the filter.
  assert.equal(parseFileArgument(["exe", "--decoy.nes"], { cwd }), null);
  assert.equal(parseFileArgument(["exe", "--decoy.nes", "input.a78"], { cwd }), "/tmp/working/input.a78");
});

test("parseFileArgument skips the app path only when defaultApp is true", () => {
  const cwd = "/tmp/working";
  // With defaultApp, argv[1] is the app path, not a file.
  assert.equal(parseFileArgument(["exe", "app.nes"], { defaultApp: true, cwd }), null);
  // Without defaultApp, argv[1] is a real argument and a supported one is taken.
  assert.equal(parseFileArgument(["exe", "app.nes"], { cwd }), "/tmp/working/app.nes");
});

test("parseFileArgument treats -- as literal mode", () => {
  const cwd = "/tmp/working";
  assert.equal(parseFileArgument(["exe", "--", "-weird.nes"], { cwd }), "/tmp/working/-weird.nes");
  // Without the literal marker a leading-dash token is a switch.
  assert.equal(parseFileArgument(["exe", "-weird.nes"], { cwd }), null);
});

test("parseFileArgument resolves a relative path against cwd", () => {
  assert.equal(
    parseFileArgument(["exe", "games/input.nes"], { cwd: "/tmp/working" }),
    "/tmp/working/games/input.nes",
  );
});

test("parseFileArgument ignores unsupported extensions and keeps the last supported candidate", () => {
  const cwd = "/tmp/working";
  assert.equal(
    parseFileArgument(["exe", "a.zip", "b.nes", "c.txt", "d.a78"], { cwd }),
    "/tmp/working/d.a78",
  );
});

test("parseFileArgument never turns a file: URL into a path", () => {
  const cwd = "/tmp/working";
  assert.equal(parseFileArgument(["exe", "file:///games/input.nes"], { cwd }), null);
  // The check is case-insensitive and runs before resolution, so a URL whose
  // basename ends .nes is still refused.
  assert.equal(parseFileArgument(["exe", "FILE:///games/input.nes"], { cwd }), null);
});

test("parseFileArgument returns null for empty or single-element argv", () => {
  assert.equal(parseFileArgument([], {}), null);
  assert.equal(parseFileArgument(["exe"], {}), null);
  assert.equal(parseFileArgument(null, {}), null);
});

test("installOpenFile registers a listener, prevents default and ignores a non-string path", () => {
  const app = fakeApp();
  const received = [];
  const dispose = installOpenFile(app, { onPath: value => received.push(value) });
  assert.equal(app.count("open-file"), 1);

  const event = { prevented: false, preventDefault() { this.prevented = true; } };
  app.emit("open-file", event, "/games/input.nes");
  assert.equal(event.prevented, true);
  assert.deepEqual(received, ["/games/input.nes"]);

  app.emit("open-file", event, 42);
  app.emit("open-file", event, "");
  assert.deepEqual(received, ["/games/input.nes"]);

  dispose();
  assert.equal(app.count("open-file"), 0);
});

test("installOpenFile's disposer removes exactly its own listener", () => {
  const app = fakeApp();
  const received = [];
  const dispose = installOpenFile(app, { onPath: value => received.push(value) });
  const other = () => received.push("other");
  app.on("open-file", other);

  dispose();
  assert.equal(app.count("open-file"), 1);
  app.emit("open-file", { preventDefault() {} }, "/games/input.nes");
  assert.deepEqual(received, ["other"]);
});

test("installSingleInstance prefers additionalData.filePath over argv", () => {
  const app = fakeApp();
  const received = [];
  installSingleInstance(app, { onFile: value => received.push(value) });
  app.emit("second-instance", {}, ["exe", "/games/from-argv.nes"], "/tmp/working", { filePath: "/games/from-data.nes" });
  assert.deepEqual(received, ["/games/from-data.nes"]);
});

test("installSingleInstance falls back to argv against the working directory", () => {
  const app = fakeApp();
  const received = [];
  installSingleInstance(app, { onFile: value => received.push(value) });
  app.emit("second-instance", {}, ["exe", "games/from-argv.nes"], "/tmp/working", null);
  assert.deepEqual(received, ["/tmp/working/games/from-argv.nes"]);
});

test("installSingleInstance falls back to argv for a non-object or array additionalData", () => {
  const app = fakeApp();
  const received = [];
  installSingleInstance(app, { onFile: value => received.push(value) });
  app.emit("second-instance", {}, ["exe", "/games/input.nes"], "/tmp/working", ["nope"]);
  app.emit("second-instance", {}, ["exe", "/games/input.nes"], "/tmp/working", "nope");
  assert.deepEqual(received, ["/games/input.nes", "/games/input.nes"]);
});

test("installSingleInstance focuses before it forwards the file", () => {
  const app = fakeApp();
  const order = [];
  installSingleInstance(app, {
    onFile: () => order.push("file"),
    focusWindow: () => order.push("focus"),
  });
  app.emit("second-instance", {}, ["exe", "/games/input.nes"], "/tmp/working", { filePath: "/games/input.nes" });
  assert.deepEqual(order, ["focus", "file"]);
});

test("installSingleInstance never forwards without a path", () => {
  const app = fakeApp();
  let calls = 0;
  installSingleInstance(app, { onFile: () => { calls += 1; }, focusWindow: () => {} });
  app.emit("second-instance", {}, ["exe"], "/tmp/working", null);
  app.emit("second-instance", {}, ["exe"], "/tmp/working", {});
  assert.equal(calls, 0);
});

test("focusWindow returns false for a missing or destroyed window", () => {
  assert.equal(focusWindow(null, {}), false);
  const { win, calls } = fakeWindow({ destroyed: true });
  assert.equal(focusWindow(win, {}), false);
  assert.deepEqual(calls, []);
});

test("focusWindow restores a minimized window, then shows and focuses it", () => {
  const { win, calls } = fakeWindow({ minimized: true });
  assert.equal(focusWindow(win, {}), true);
  assert.deepEqual(calls, ["restore", "show", "focus"]);

  const visible = fakeWindow();
  assert.equal(focusWindow(visible.win, {}), true);
  assert.deepEqual(visible.calls, ["show", "focus"]);
});

test("focusWindow steals focus only on darwin", () => {
  const app = { focusCalls: [], focus(options) { this.focusCalls.push(options); } };

  const mac = fakeWindow();
  focusWindow(mac.win, { app, platform: "darwin" });
  assert.deepEqual(app.focusCalls, [{ steal: true }]);

  app.focusCalls = [];
  const linux = fakeWindow();
  focusWindow(linux.win, { app, platform: "linux" });
  assert.deepEqual(app.focusCalls, []);
});

test("acquireSingleInstance passes undefined or { filePath } and returns the boolean", () => {
  const app = fakeApp({ lockResult: true });
  assert.equal(acquireSingleInstance(app), true);
  assert.deepEqual(app.lockCalls, [undefined]);

  app.lockResult = false;
  assert.equal(acquireSingleInstance(app, { filePath: "/games/input.nes" }), false);
  assert.deepEqual(app.lockCalls, [undefined, { filePath: "/games/input.nes" }]);
});
