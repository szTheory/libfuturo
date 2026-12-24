// SPDX-License-Identifier: Apache-2.0
// Unit table for the desktop recents store and its IPC surface. Plain Node: it
// requires electron/recents.cjs, which has no Electron import, so the cap, the
// path-free list, the changed-file refusal and the sender validation are locked
// without launching Electron.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import fsp from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  RECENTS_FILE_NAME,
  RECENTS_LIMIT,
  STATE_CHANNEL,
  REQUEST_CHANNEL,
  OPEN_CHANNEL,
  STATUS_CHANNEL,
  displayName,
  systemFor,
  createRecents,
  createRecentsIpc,
} = require("../../electron/recents.cjs");

async function tempDir(t) {
  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), "libfuturo-recents-"));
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
    async emit(channel, ...args) {
      for (const handler of listeners.get(channel) ?? []) await handler(...args);
    },
    count(channel) {
      return (listeners.get(channel) ?? []).length;
    },
  };
}

test("displayName strips the path and extension, drops controls and caps the label", () => {
  assert.equal(displayName("/a/b/Super Mario Bros.nes"), "Super Mario Bros");
  assert.equal(displayName("Game.a78"), "Game");
  assert.equal(displayName("..nes"), ".");
  assert.equal(displayName(""), "Untitled game");
  assert.equal(displayName("bad\u0000name.nes"), "badname");
  assert.equal(displayName(`${"x".repeat(120)}.nes`).length, 80);
});

test("systemFor reads the machine from the file extension", () => {
  assert.equal(systemFor("Game.nes"), "nes");
  assert.equal(systemFor("Game.NES"), "nes");
  assert.equal(systemFor("Game.a78"), "a78");
  assert.equal(systemFor("Game.bin"), "a78");
});

test("the store keeps the newest names and never lists a path", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, RECENTS_FILE_NAME);
  let clock = 0;
  const recents = createRecents({ file, now: () => ++clock });
  for (let index = 0; index <= RECENTS_LIMIT; index += 1) {
    recents.record({
      path: path.join(dir, `game-${index}.nes`),
      name: `game-${index}.nes`,
      size: 4,
    });
  }

  const list = recents.list();
  assert.equal(list.length, RECENTS_LIMIT);
  assert.deepEqual(
    list.map(entry => entry.name),
    Array.from({ length: RECENTS_LIMIT }, (_, index) => `game-${RECENTS_LIMIT - index}`),
  );
  for (const entry of list) {
    assert.equal(Object.prototype.hasOwnProperty.call(entry, "path"), false);
    assert.equal(typeof entry.id, "string");
    assert.equal(entry.system, "nes");
  }
});

test("the store persists under the profile and reads back", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, RECENTS_FILE_NAME);
  createRecents({ file }).record({ path: path.join(dir, "a.a78"), name: "a.a78", size: 10 });
  const reopened = createRecents({ file });
  assert.deepEqual(reopened.list().map(entry => entry.name), ["a"]);
});

test("a corrupt store reads as empty", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, RECENTS_FILE_NAME);
  fs.writeFileSync(file, "not json");
  assert.deepEqual(createRecents({ file }).list(), []);
});

test("open re-reads a recent and refuses a missing or changed file", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, RECENTS_FILE_NAME);
  const game = path.join(dir, "game.nes");
  fs.writeFileSync(game, Buffer.alloc(8));
  const recents = createRecents({ file });
  const { id } = recents.record({ path: game, name: "game.nes", size: 8 });

  const opened = [];
  const result = await recents.open(id, {
    openPath: async target => {
      opened.push(target);
      return { ok: true };
    },
  });
  assert.deepEqual(result, { ok: true });
  assert.deepEqual(opened, [game]);

  fs.writeFileSync(game, Buffer.alloc(9));
  assert.deepEqual(
    await recents.open(id, { openPath: async () => ({ ok: true }) }),
    { ok: false, reason: "changed" },
  );

  fs.rmSync(game);
  assert.deepEqual(
    await recents.open(id, { openPath: async () => ({ ok: true }) }),
    { ok: false, reason: "missing" },
  );

  assert.deepEqual(
    await recents.open("nope", { openPath: async () => ({ ok: true }) }),
    { ok: false, reason: "missing" },
  );
  assert.deepEqual(
    await recents.open(null, { openPath: async () => ({ ok: true }) }),
    { ok: false, reason: "missing" },
  );
});

test("the IPC answers only an authorized app frame and sends names only", async t => {
  const dir = await tempDir(t);
  const file = path.join(dir, RECENTS_FILE_NAME);
  const game = path.join(dir, "ipc.nes");
  fs.writeFileSync(game, Buffer.alloc(4));
  const recents = createRecents({ file });
  const { id } = recents.record({ path: game, name: "ipc.nes", size: 4 });

  const ipc = fakeIpc();
  const { sends, win } = fakeWindow();
  const authorized = { sender: "app-frame" };
  const opened = [];
  const surface = createRecentsIpc({
    ipc,
    recents,
    getWindow: () => win,
    isAuthorizedEvent: event => event === authorized,
    openPath: async target => {
      opened.push(target);
      return { ok: true };
    },
  });
  t.after(() => surface.dispose());

  // An unauthorized request sends nothing.
  await ipc.emit(REQUEST_CHANNEL, { sender: "elsewhere" });
  assert.equal(sends.length, 0);

  // An authorized request sends names and ids, never the profile or the path.
  await ipc.emit(REQUEST_CHANNEL, authorized);
  assert.equal(sends.length, 1);
  assert.equal(sends[0].channel, STATE_CHANNEL);
  assert.deepEqual(sends[0].payload, [{ id, name: "ipc", system: "nes" }]);
  assert.equal(JSON.stringify(sends[0].payload).includes(dir), false);
  assert.equal(JSON.stringify(sends[0].payload).includes("path"), false);

  // An unauthorized open is ignored.
  await ipc.emit(OPEN_CHANNEL, { sender: "elsewhere" }, { id });
  assert.deepEqual(opened, []);

  // A non-string id is ignored.
  await ipc.emit(OPEN_CHANNEL, authorized, { id: 42 });
  assert.deepEqual(opened, []);

  // A valid open goes through openPath and then sends the fresh list.
  await ipc.emit(OPEN_CHANNEL, authorized, { id });
  assert.deepEqual(opened, [game]);
  assert.equal(sends.at(-1).channel, STATE_CHANNEL);

  // A missing recent sends a reason enum only.
  fs.rmSync(game);
  await ipc.emit(OPEN_CHANNEL, authorized, { id });
  const status = sends.at(-1);
  assert.equal(status.channel, STATUS_CHANNEL);
  assert.deepEqual(status.payload, { reason: "missing" });
  assert.equal(JSON.stringify(status.payload).includes(dir), false);
});
