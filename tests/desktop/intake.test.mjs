// SPDX-License-Identifier: Apache-2.0
// Unit table for the OS intake (OPEN-01, OPEN-06). Plain Node: it requires
// electron/intake.cjs, which has no Electron import, so the bounded reader,
// the last-wins queue, the same-path dedupe and the dialog options are locked
// without launching Electron.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import fsp from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const require = createRequire(import.meta.url);
const {
  MAX_BYTES,
  SUPPORTED_EXTENSIONS,
  INTAKE_REASONS,
  isSupportedName,
  readGameFile,
  createIntake,
  openGameDialog,
  payloadExtensions,
} = require("../../electron/intake.cjs");

const ELECTRON_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../electron");
const POSIX = process.platform !== "win32";

async function tempDir(t) {
  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), "libfuturo-intake-"));
  t.after(() => fsp.rm(dir, { recursive: true, force: true }));
  return dir;
}

function fakeWindow() {
  const sends = [];
  return {
    sends,
    win: {
      webContents: {
        send(channel, payload) {
          sends.push({ channel, payload });
        },
      },
      isDestroyed: () => false,
    },
  };
}

function fakeIpc() {
  const listeners = new Map();
  return {
    on(channel, handler) {
      listeners.set(channel, [...(listeners.get(channel) ?? []), handler]);
    },
    removeListener(channel, handler) {
      listeners.set(channel, (listeners.get(channel) ?? []).filter(entry => entry !== handler));
    },
    emit(channel, ...args) {
      for (const handler of listeners.get(channel) ?? []) handler(...args);
    },
    count(channel) {
      return (listeners.get(channel) ?? []).length;
    },
  };
}

// Count the pre-stat calls without changing the result, to prove a deduped
// request does not read the file again.
function countStatCalls() {
  const original = fsp.stat;
  let calls = 0;
  fsp.stat = async (...args) => {
    calls += 1;
    return original(...args);
  };
  return {
    calls: () => calls,
    restore: () => {
      fsp.stat = original;
    },
  };
}

test("the intake module imports no Electron and pins the public constants", () => {
  const source = fs.readFileSync(path.join(ELECTRON_DIR, "intake.cjs"), "utf8");
  assert.equal(/require\(\s*["']electron["']\s*\)/.test(source), false);
  assert.equal(MAX_BYTES, 64 * 1024 * 1024);
  assert.deepEqual([...SUPPORTED_EXTENSIONS], [".nes", ".a78", ".bin", ".gb", ".gbc", ".sms", ".gg", ".md", ".gen", ".pce", ".ws", ".wsc", ".ngc", ".ngp", ".gnmv"]);
  assert.deepEqual(
    [...INTAKE_REASONS].sort(),
    ["empty", "not-file", "too-large", "unreadable", "unsupported"],
  );
});

test("isSupportedName is case-insensitive and rejects an unknown extension", () => {
  for (const name of ["game.NES", "game.a78", "game.Bin", "game.GB", "game.gbc", "game.sms", "game.gg", "game.md", "game.GEN"]) {
    assert.equal(isSupportedName(name), true, `${name} must be supported`);
  }
  for (const name of ["game.zip", "game.txt", "game", "", null, undefined]) {
    assert.equal(isSupportedName(name), false, `${name} must be rejected`);
  }
});

test("a release with the Game Boy core offers .gb and .gbc", async t => {
  const dir = await tempDir(t);
  const offered = async roles => {
    await fsp.writeFile(path.join(dir, "manifest.json"),
      JSON.stringify({ files: roles.map(role => ({ name: role, role })) }));
    return payloadExtensions(dir);
  };
  assert.deepEqual(await offered(["nes-module", "gb-module"]), [".nes", ".gb", ".gbc"]);
  assert.deepEqual(await offered(["nes-module"]), [".nes"]);
});

test("a release with the Cogmaster core offers .sms and .gg", async t => {
  const dir = await tempDir(t);
  await fsp.writeFile(path.join(dir, "manifest.json"),
    JSON.stringify({ files: ["nes-module", "sms-module"].map(role => ({ name: role, role })) }));
  assert.deepEqual(payloadExtensions(dir), [".nes", ".sms", ".gg"]);
});

test("the preload drop policy matches the intake policy", () => {
  // The preload cannot import the intake (a sandboxed preload may require only
  // "electron"), so its copy is evaluated from source here and pinned equal.
  const source = fs.readFileSync(path.join(ELECTRON_DIR, "preload.cjs"), "utf8");
  const start = source.indexOf("const MAX_BYTES =");
  const end = source.indexOf("function hasFiles");
  assert.ok(start >= 0 && end > start, "the preload policy block is present");
  const block = source.slice(start, end);
  const context = {};
  vm.createContext(context);
  vm.runInContext(
    `${block}\n;globalThis.__policy = { MAX_BYTES, SUPPORTED_EXTENSIONS, isSupportedName, classifyDrop };`,
    context,
  );
  const policy = context.__policy;

  assert.equal(policy.MAX_BYTES, MAX_BYTES);
  assert.deepEqual([...policy.SUPPORTED_EXTENSIONS], [...SUPPORTED_EXTENSIONS]);

  // Extension handling must agree on every name shape, including a dotfile
  // named exactly ".nes" (path.extname -> "" -> unsupported) and "..nes"
  // (path.extname -> ".nes" -> supported).
  const names = [
    ".nes", "..nes", "...nes", ".a78", ".nes.nes", "game.NES", "game.a78",
    "game.Bin", "game.zip", "game.txt", "game", "", "a.b.nes", "game.",
    null, undefined,
  ];
  for (const name of names) {
    assert.equal(
      policy.isSupportedName(name),
      isSupportedName(name),
      `isSupportedName(${JSON.stringify(name)}) must match the intake`,
    );
  }

  // Order and size: extension first, then a zero-size (directory) drop as
  // not-file, then the > 64 MiB bound with exactly 64 MiB accepted.
  assert.equal(policy.classifyDrop("notes.txt", MAX_BYTES + 1), "unsupported", "extension is checked before size");
  assert.equal(policy.classifyDrop("game.nes", 0), "not-file", "a zero-size drop is a directory, not empty");
  assert.equal(policy.classifyDrop("game.nes", MAX_BYTES), null, "exactly 64 MiB is accepted");
  assert.equal(policy.classifyDrop("game.nes", MAX_BYTES + 1), "too-large");
});

test("readGameFile returns the basename and exact bytes for a regular .nes", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, "input.nes");
  const bytes = Buffer.from([0x4e, 0x45, 0x53, 0x1a, 0x02, 0x01, 0x00, 0x00]);
  await fsp.writeFile(file, bytes);

  const result = await readGameFile(file);
  assert.equal(result.ok, true);
  assert.equal(result.name, "input.nes");
  assert.equal(result.bytes.length, bytes.length);
  assert.equal(result.bytes.equals(bytes), true);
  assert.equal(Object.prototype.hasOwnProperty.call(result, "path"), false);
});

test("readGameFile accepts a symlink to a regular file", async t => {
  const dir = await tempDir(t);
  const target = path.join(dir, "real.nes");
  const link = path.join(dir, "alias.nes");
  await fsp.writeFile(target, Buffer.from([0x4e, 0x45, 0x53, 0x1a]));
  await fsp.symlink(target, link);

  const result = await readGameFile(link);
  assert.equal(result.ok, true);
  assert.equal(result.name, "alias.nes");
  assert.equal(result.bytes.length, 4);
});

test("readGameFile rejects unsupported extensions before touching the filesystem", async t => {
  const dir = await tempDir(t);
  await fsp.writeFile(path.join(dir, "game.txt"), "not a game");
  await fsp.writeFile(path.join(dir, "game.zip"), "not a game");
  // A directory named plain.txt must still be rejected as unsupported, which
  // pins the extension-before-stat order.
  await fsp.mkdir(path.join(dir, "plain.txt"));

  for (const name of ["game.txt", "game.zip", "plain.txt"]) {
    const result = await readGameFile(path.join(dir, name));
    assert.equal(result.ok, false, name);
    assert.equal(result.reason, "unsupported", name);
  }
});

test("readGameFile rejects a directory, a FIFO and a device without blocking", { skip: !POSIX }, async t => {
  const dir = await tempDir(t);
  const directory = path.join(dir, "dir.nes");
  await fsp.mkdir(directory);
  const fifo = path.join(dir, "pipe.nes");
  execFileSync("mkfifo", [fifo]);
  const device = path.join(dir, "zero.nes");
  await fsp.symlink("/dev/zero", device);

  const rows = [
    { name: "dir.nes", reason: "not-file" },
    { name: "pipe.nes", reason: "not-file" },
    { name: "zero.nes", reason: "not-file" },
  ];
  for (const row of rows) {
    const result = await readGameFile(path.join(dir, row.name));
    assert.equal(result.ok, false, row.name);
    assert.equal(result.reason, row.reason, `${row.name} must reach ${row.reason}, not ${result.reason}`);
  }
});

test("readGameFile accepts exactly 64 MiB and rejects 64 MiB plus one", async t => {
  const dir = await tempDir(t);
  // The bound is `>` (not `>=`), so exactly MAX_BYTES must be accepted; a
  // `>=` regression would reject it even though the copy says "over 64 MiB".
  const exact = path.join(dir, "exact.nes");
  await fsp.writeFile(exact, "");
  await fsp.truncate(exact, MAX_BYTES);
  const accepted = await readGameFile(exact);
  assert.equal(accepted.ok, true, "exactly 64 MiB is accepted");
  assert.equal(accepted.bytes.length, MAX_BYTES);

  const over = path.join(dir, "over.nes");
  await fsp.writeFile(over, "");
  await fsp.truncate(over, MAX_BYTES + 1);
  const rejected = await readGameFile(over);
  assert.equal(rejected.ok, false);
  assert.equal(rejected.reason, "too-large");
});

test("readGameFile rejects a 64 MiB plus one sparse file before any read", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, "huge.nes");
  await fsp.writeFile(file, "");
  await fsp.truncate(file, MAX_BYTES + 1);

  const result = await readGameFile(file);
  assert.equal(result.ok, false);
  assert.equal(result.reason, "too-large");
});

test("readGameFile rejects an empty file and a missing path", async t => {
  const dir = await tempDir(t);
  const empty = path.join(dir, "zero.nes");
  await fsp.writeFile(empty, "");
  const emptyResult = await readGameFile(empty);
  assert.equal(emptyResult.reason, "empty");

  const missingResult = await readGameFile(path.join(dir, "missing.nes"));
  assert.equal(missingResult.reason, "unreadable");
});

test("readGameFile treats a short read as unreadable", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, "short.nes");
  await fsp.writeFile(file, "12345678");

  const originalOpen = fsp.open;
  fsp.open = async () => ({
    stat: async () => ({ isFile: () => true, size: 8 }),
    read: async () => ({ bytesRead: 0 }),
    close: async () => {},
  });
  try {
    const result = await readGameFile(file);
    assert.equal(result.ok, false);
    assert.equal(result.reason, "unreadable");
  } finally {
    fsp.open = originalOpen;
  }
});

test("createIntake keeps only the newest pending file until markReady", async t => {
  const dir = await tempDir(t);
  const a = path.join(dir, "a.nes");
  const b = path.join(dir, "b.nes");
  await fsp.writeFile(a, Buffer.from([1, 2, 3]));
  await fsp.writeFile(b, Buffer.from([4, 5, 6, 7]));

  const { sends, win } = fakeWindow();
  const ipc = fakeIpc();
  const intake = createIntake({ ipc, getWindow: () => win, isAuthorizedEvent: () => true });
  t.after(() => intake.dispose());

  await intake.openPath(a);
  await intake.openPath(b);
  assert.equal(sends.length, 0, "nothing is sent before readiness");

  intake.markReady();
  assert.equal(sends.length, 1);
  assert.equal(sends[0].channel, "lf:open-game");
  assert.equal(sends[0].payload.name, "b.nes");
  assert.deepEqual(Object.keys(sends[0].payload).sort(), ["bytes", "name"]);
});

test("createIntake keeps only the newer result of two overlapping reads", async t => {
  const dir = await tempDir(t);
  const a = path.join(dir, "a.nes");
  const b = path.join(dir, "b.nes");
  await fsp.writeFile(a, Buffer.from([1]));
  await fsp.writeFile(b, Buffer.from([2]));

  const { sends, win } = fakeWindow();
  const intake = createIntake({
    ipc: fakeIpc(),
    getWindow: () => win,
    isAuthorizedEvent: () => true,
  });
  t.after(() => intake.dispose());
  intake.markReady();

  await Promise.all([intake.openPath(a), intake.openPath(b)]);
  assert.equal(sends.length, 1);
  assert.equal(sends[0].payload.name, "b.nes");
});

test("createIntake dedupes an identical path within 100 ms and reads it again after", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, "game.nes");
  await fsp.writeFile(file, Buffer.from([1, 2, 3]));

  const { sends, win } = fakeWindow();
  const intake = createIntake({
    ipc: fakeIpc(),
    getWindow: () => win,
    isAuthorizedEvent: () => true,
  });
  t.after(() => intake.dispose());
  intake.markReady();

  const counter = countStatCalls();
  try {
    const first = await intake.openPath(file);
    const second = await intake.openPath(file);
    assert.equal(first.ok, true);
    assert.deepEqual(second, { deduped: true });
    assert.equal(sends.length, 1, "one send inside the dedupe window");
    assert.equal(counter.calls(), 1, "one read inside the dedupe window");

    await new Promise(resolve => setTimeout(resolve, 150));
    const third = await intake.openPath(file);
    assert.equal(third.ok, true);
    assert.equal(sends.length, 2, "the same path after 100 ms loads again");
    assert.equal(counter.calls(), 2);
  } finally {
    counter.restore();
  }
});

test("createIntake sends a rejection reason from the enum", async t => {
  const dir = await tempDir(t);
  const directory = path.join(dir, "rejected.nes");
  await fsp.mkdir(directory);

  const { sends, win } = fakeWindow();
  const intake = createIntake({
    ipc: fakeIpc(),
    getWindow: () => win,
    isAuthorizedEvent: () => true,
  });
  t.after(() => intake.dispose());
  intake.markReady();

  const rejected = await intake.openPath(directory);
  assert.equal(rejected.ok, false);
  assert.equal(rejected.reason, "not-file");
  assert.equal(sends.length, 1);
  assert.equal(sends[0].channel, "lf:open-status");
  assert.deepEqual(sends[0].payload, { reason: "not-file" });
  assert.equal(INTAKE_REASONS.includes(sends[0].payload.reason), true);

  const unsupported = await intake.openPath(path.join(dir, "game.txt"));
  assert.equal(unsupported.reason, "unsupported");
  assert.equal(sends[1].channel, "lf:open-status");
  assert.deepEqual(sends[1].payload, { reason: "unsupported" });
});

test("createIntake holds a rejection until readiness, then flushes it", async t => {
  const dir = await tempDir(t);
  const directory = path.join(dir, "rejected.nes");
  await fsp.mkdir(directory);

  const { sends, win } = fakeWindow();
  const intake = createIntake({
    ipc: fakeIpc(),
    getWindow: () => win,
    isAuthorizedEvent: () => true,
  });
  t.after(() => intake.dispose());

  await intake.openPath(directory);
  assert.equal(sends.length, 0, "a rejection before readiness is not lost");
  intake.markReady();
  assert.equal(sends.length, 1);
  assert.deepEqual(sends[0], { channel: "lf:open-status", payload: { reason: "not-file" } });
});

test("createIntake routes a rejection status through the injected send seam", async t => {
  const dir = await tempDir(t);
  const directory = path.join(dir, "rejected.nes");
  await fsp.mkdir(directory);

  // No live window: without the seam the status would be lost. The seam must
  // carry both the game payload and the rejection status.
  const sent = [];
  const intake = createIntake({
    ipc: fakeIpc(),
    getWindow: () => null,
    isAuthorizedEvent: () => true,
    send: message => sent.push(message),
  });
  t.after(() => intake.dispose());
  intake.markReady();

  const rejected = await intake.openPath(directory);
  assert.equal(rejected.reason, "not-file");
  assert.equal(sent.length, 1);
  assert.deepEqual(sent[0], { channel: "lf:open-status", reason: "not-file" });
});

test("createIntake ignores an unauthorized ready event and dispose removes its listener", async t => {
  const { sends, win } = fakeWindow();
  const ipc = fakeIpc();
  const intake = createIntake({
    ipc,
    getWindow: () => win,
    isAuthorizedEvent: (event, target) => event?.authorized === true && target === win,
  });

  ipc.emit("lf:open-ready", { authorized: false });
  assert.equal(intake.isReady(), false, "an unauthorized ready event is ignored");
  ipc.emit("lf:open-ready", { authorized: true });
  assert.equal(intake.isReady(), true);

  assert.equal(ipc.count("lf:open-ready"), 1);
  intake.dispose();
  assert.equal(ipc.count("lf:open-ready"), 0);
  assert.equal(sends.length, 0);
});

test("createIntake queues an open during a reload and delivers it on the next ready", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, "reload.nes");
  await fsp.writeFile(file, Buffer.from([1, 2, 3]));

  const { sends, win } = fakeWindow();
  const intake = createIntake({
    ipc: fakeIpc(),
    getWindow: () => win,
    isAuthorizedEvent: () => true,
  });
  t.after(() => intake.dispose());
  intake.markReady();
  assert.equal(intake.isReady(), true);

  // Controllers and Settings use same-document navigation. Their Back action
  // must leave the current preload ready to receive a game.
  intake.resetOnNavigation({ isMainFrame: true, isSameDocument: true });
  assert.equal(intake.isReady(), true);
  intake.resetOnNavigation({ isMainFrame: false, isSameDocument: false });
  assert.equal(intake.isReady(), true);
  // A reload tears down the page and its preload; queue the next file.
  intake.resetOnNavigation({ isMainFrame: true, isSameDocument: false });
  assert.equal(intake.isReady(), false);
  const result = await intake.openPath(file);
  assert.equal(result.ok, true);
  assert.equal(sends.length, 0, "nothing is sent while the renderer is reloading");
  assert.equal(intake.hasPending(), true, "the file is queued during the reload");

  // The new page re-announces readiness; the queued file is flushed.
  intake.markReady();
  assert.equal(sends.length, 1);
  assert.equal(sends[0].channel, "lf:open-game");
  assert.equal(sends[0].payload.name, "reload.nes");
  assert.equal(intake.hasPending(), false);
});

test("openGameDialog pins the filter, openFile, dontAddToRecent and no multiSelections", async () => {
  const calls = [];
  const opened = [];
  const win = { id: "fake" };
  let options = null;
  const result = await openGameDialog({
    win,
    showOpenDialog: async (target, dialogOptions) => {
      calls.push({ target, dialogOptions });
      options = dialogOptions;
      return { canceled: false, filePaths: ["/tmp/input.nes"] };
    },
    openPath: async filePath => {
      opened.push(filePath);
    },
  });

  assert.deepEqual(result, { opened: true });
  assert.equal(calls.length, 1);
  assert.equal(calls[0].target, win);
  assert.equal(options.title, "Open Game");
  assert.deepEqual(options.properties, ["openFile", "dontAddToRecent"]);
  assert.equal(options.properties.includes("multiSelections"), false);
  assert.deepEqual(options.filters, [{ name: "Game files", extensions: ["nes", "a78", "bin", "gb", "gbc", "sms", "gg", "md", "gen", "pce", "ws", "wsc", "ngc", "ngp", "gnmv"] }]);
  assert.deepEqual(opened, ["/tmp/input.nes"]);
});

test("openGameDialog changes nothing when the dialog is canceled", async () => {
  const opened = [];
  const result = await openGameDialog({
    win: {},
    showOpenDialog: async () => ({ canceled: true, filePaths: [] }),
    openPath: async filePath => {
      opened.push(filePath);
    },
  });
  assert.deepEqual(result, { opened: false });
  assert.deepEqual(opened, []);
});

test("openGameDialog ignores a malformed file path", async () => {
  const opened = [];
  for (const filePaths of [[42], [""], [null]]) {
    const result = await openGameDialog({
      win: {},
      showOpenDialog: async () => ({ canceled: false, filePaths }),
      openPath: async filePath => {
        opened.push(filePath);
      },
    });
    assert.deepEqual(result, { opened: false }, `filePaths ${JSON.stringify(filePaths)}`);
  }
  assert.deepEqual(opened, []);
});

test("openGameDialog opens a chosen path exactly once", async () => {
  const opened = [];
  const result = await openGameDialog({
    win: {},
    showOpenDialog: async () => ({ canceled: false, filePaths: ["/tmp/game.a78"] }),
    openPath: async filePath => {
      opened.push(filePath);
    },
  });
  assert.deepEqual(result, { opened: true });
  assert.deepEqual(opened, ["/tmp/game.a78"]);
});
