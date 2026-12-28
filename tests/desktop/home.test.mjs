// SPDX-License-Identifier: Apache-2.0
// Unit table for the desktop home service: remembered folders, a bounded
// listing and open-by-id. Plain Node: it requires electron/home.cjs, which has
// no Electron import, so ordering, classification, containment, the id map and
// the sender validation are locked without launching Electron. Every response
// is asserted path-free.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import fsp from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { createHash } from "node:crypto";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  HOME_FILE_NAME,
  MAX_ENTRIES,
  REQUEST_CHANNEL,
  LIST_CHANNEL,
  ADD_FOLDER_CHANNEL,
  REMOVE_ROOT_CHANNEL,
  OPEN_CHANNEL,
  createHome,
  openDirectoryDialog,
  createHomeIpc,
} = require("../../electron/home.cjs");

function idOf(target) {
  return createHash("sha256").update(String(target)).digest("hex").slice(0, 16);
}

async function tempDir(t) {
  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), "libfuturo-home-"));
  t.after(() => fsp.rm(dir, { recursive: true, force: true }));
  return dir;
}

// A nested fixture. Symlinks are best effort: Windows may refuse to create them
// without a privilege, in which case the symlink assertions are skipped.
async function fixture(t) {
  const base = await tempDir(t);
  const root = path.join(base, "roms");
  await fsp.mkdir(path.join(root, "Sub", "Deep"), { recursive: true });
  await fsp.mkdir(path.join(root, "empty"));
  await fsp.writeFile(path.join(root, "Zelda.nes"), Buffer.alloc(8));
  await fsp.writeFile(path.join(root, "Pitfall.a78"), Buffer.alloc(8));
  await fsp.writeFile(path.join(root, "notes.txt"), "hello");
  await fsp.writeFile(path.join(root, "readme.bin"), Buffer.alloc(8));
  await fsp.writeFile(path.join(root, "Empty.nes"), Buffer.alloc(0));
  await fsp.writeFile(path.join(root, ".hidden.nes"), Buffer.alloc(8));
  await fsp.writeFile(path.join(root, "Sub", "Mario.nes"), Buffer.alloc(8));
  await fsp.writeFile(path.join(root, "Sub", "Deep", "Game.a78"), Buffer.alloc(8));
  const outside = path.join(base, "outside.nes");
  await fsp.writeFile(outside, Buffer.alloc(8));
  let symlinks = false;
  try {
    await fsp.symlink(outside, path.join(root, "link.nes"), "file");
    await fsp.symlink(path.join(root, "Sub"), path.join(root, "dirlink"), "dir");
    symlinks = true;
  } catch {
    symlinks = false;
  }
  return { base, root, outside, symlinks };
}

function assertPathFree(value, forbidden = []) {
  const text = JSON.stringify(value);
  assert.equal(text.includes('"path"'), false, "a response must not carry a path field");
  for (const token of forbidden) {
    assert.equal(text.includes(token), false, `a response must not contain ${token}`);
  }
}

function assertEntryShape(entry) {
  assert.deepEqual(
    Object.keys(entry).sort(),
    ["id", "kind", "name", "reason", "supported", "system"],
  );
}

function fakeIpc() {
  const handlers = new Map();
  return {
    handle(channel, handler) {
      handlers.set(channel, handler);
    },
    removeHandler(channel) {
      handlers.delete(channel);
    },
    async invoke(channel, event, ...args) {
      const handler = handlers.get(channel);
      if (!handler) throw new Error(`no handler for ${channel}`);
      return handler(event, ...args);
    },
    has(channel) {
      return handlers.has(channel);
    },
  };
}

test("the folder picker can add only a listed directory and never exposes its path", async t => {
  const { base, root } = await fixture(t);
  const home = createHome({
    file: path.join(base, HOME_FILE_NAME),
    realpath: target => fsp.realpath(target === os.homedir() ? base : target),
  });
  const first = await home.browse();
  const folder = first.entries.find(entry => entry.name === "roms");
  assert.ok(folder);
  assert.equal(JSON.stringify(first).includes(base), false);
  assert.deepEqual(home.listRoots(), []);
  assert.equal((await home.browse(idOf(path.join(root, "Sub")), true)).ok, false);
  const nested = await home.browse(folder.id);
  assert.equal(nested.parent, first.id);
  assert.equal(nested.entries.some(entry => entry.name === "Zelda.nes"), false);
  assert.equal((await home.browse(folder.id, true)).added, true);
  assert.deepEqual(home.listRoots(), [folder]);
});

test("a root is remembered, listed by name and id, and persists", async t => {
  const { base, root } = await fixture(t);
  const file = path.join(base, HOME_FILE_NAME);
  const home = createHome({ file });
  assert.deepEqual(home.listRoots(), []);

  const added = await home.addRoot(root);
  assert.equal(added.ok, true);
  // addRoot stores the real path, so the id is the hash of the resolved root.
  assert.deepEqual(added.root, { id: idOf(await fsp.realpath(root)), name: "roms" });
  assert.deepEqual(added.roots, [added.root]);
  assertPathFree(added, [base, root]);

  const duplicate = await home.addRoot(root);
  assert.deepEqual(duplicate, { ok: false, reason: "duplicate", roots: [added.root] });
  assertPathFree(duplicate, [base, root]);

  const notFolder = await home.addRoot(path.join(root, "Zelda.nes"));
  assert.equal(notFolder.ok, false);
  assert.equal(notFolder.reason, "not-folder");
  assertPathFree(notFolder, [base, root]);

  const missing = await home.addRoot(path.join(base, "nope"));
  assert.equal(missing.reason, "missing");
  assertPathFree(missing, [base, root]);

  const reopened = createHome({ file });
  assert.deepEqual(reopened.listRoots(), [added.root]);
  assertPathFree(reopened.listRoots(), [base, root]);
});

test("a corrupt home file reads as no roots", async t => {
  const { base } = await fixture(t);
  const file = path.join(base, HOME_FILE_NAME);
  fs.writeFileSync(file, "not json");
  assert.deepEqual(createHome({ file }).listRoots(), []);
});

test("Markdown stays out of the game list while Mega Drive .md cartridges remain playable", async t => {
  const { base, root } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);
  const image = Buffer.alloc(1024);
  image.write("SEGA", 0x100);
  await fsp.writeFile(path.join(root, "Game.MD"), image);
  await fsp.writeFile(path.join(root, "README.md"), "# Notes".repeat(100));
  const { entries } = await home.list(added.id);
  assert.deepEqual(entries.filter(entry => entry.system === "md").map(entry => entry.name), ["Game.MD"]);
  assert.equal(entries.some(entry => entry.name === "README.md"), false);
});

test("the listing puts folders, then playable games, then unsupported entries first", async t => {
  const { base, root, symlinks } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);

  const listing = await home.list(added.id);
  assert.equal(listing.ok, true);
  assert.deepEqual(listing.breadcrumb, [added]);
  assert.equal(listing.truncated, false);
  assert.deepEqual(
    listing.entries.map(entry => entry.name),
    ["empty", "Sub", "Pitfall.a78", "Zelda.nes", "Empty.nes", "notes.txt", "readme.bin"],
  );
  for (const entry of listing.entries) assertEntryShape(entry);
  assertPathFree(listing, [base, root, "path"]);

  const byName = Object.fromEntries(listing.entries.map(entry => [entry.name, entry]));
  assert.deepEqual(byName.empty, {
    id: byName.empty.id, name: "empty", kind: "folder", system: null, supported: true, reason: null,
  });
  assert.deepEqual(byName["Pitfall.a78"], {
    id: byName["Pitfall.a78"].id, name: "Pitfall.a78", kind: "file", system: "a78", supported: true, reason: null,
  });
  assert.equal(byName["Zelda.nes"].system, "nes");
  // An empty file is listed as unsupported with a reason instead of failing
  // only when the player tries to open it.
  assert.deepEqual(
    { supported: byName["Empty.nes"].supported, reason: byName["Empty.nes"].reason },
    { supported: false, reason: "empty" },
  );
  // .bin stays unsupported until its region prompt is wired through this path.
  assert.deepEqual(
    { supported: byName["readme.bin"].supported, reason: byName["readme.bin"].reason, system: byName["readme.bin"].system },
    { supported: false, reason: "unsupported", system: null },
  );
  assert.equal(byName["notes.txt"].supported, false);

  // Hidden entries and symlinks are never listed.
  assert.equal(byName[".hidden.nes"], undefined);
  if (symlinks) {
    assert.equal(byName["link.nes"], undefined);
    assert.equal(byName.dirlink, undefined);
  }
});

test("a nested folder lists with a breadcrumb and stays inside its root", async t => {
  const { base, root } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);
  const top = await home.list(added.id);
  const sub = top.entries.find(entry => entry.name === "Sub");

  const nested = await home.list(added.id, sub.id);
  assert.equal(nested.ok, true);
  assert.deepEqual(nested.breadcrumb.map(crumb => crumb.name), ["roms", "Sub"]);
  assert.deepEqual(nested.entries.map(entry => entry.name), ["Deep", "Mario.nes"]);
  assertPathFree(nested, [base, root]);

  const deep = nested.entries.find(entry => entry.name === "Deep");
  const deepest = await home.list(added.id, deep.id);
  assert.deepEqual(deepest.breadcrumb.map(crumb => crumb.name), ["roms", "Sub", "Deep"]);
  assert.deepEqual(deepest.entries.map(entry => entry.name), ["Game.a78"]);

  // A folder id from one root cannot be listed under another root.
  const second = await home.addRoot(base);
  assert.equal(second.ok, true);
  assert.deepEqual(
    await home.list(second.root.id, sub.id),
    { ok: false, reason: "missing" },
  );
});

test("a missing root or folder is reported without a path", async t => {
  const { base, root } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);
  const top = await home.list(added.id);
  const empty = top.entries.find(entry => entry.name === "empty");

  await fsp.rm(path.join(root, "empty"), { recursive: true });
  const removedFolder = await home.list(added.id, empty.id);
  assert.deepEqual(removedFolder, { ok: false, reason: "missing" });
  assertPathFree(removedFolder, [base, root]);

  await fsp.rm(root, { recursive: true });
  const removedRoot = await home.list(added.id);
  assert.deepEqual(removedRoot, { ok: false, reason: "missing" });
  assertPathFree(removedRoot, [base, root]);

  assert.deepEqual(
    await home.list("f".repeat(16)),
    { ok: false, reason: "missing" },
  );
});

test("a tampered or unknown id never resolves", async t => {
  const { base, root, outside } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);
  await home.list(added.id);

  const openPath = async () => ({ ok: true });
  for (const candidate of [
    "0".repeat(16),
    idOf(await fsp.realpath(outside)), // the real path hash, never listed
    "not-an-id",
    null,
    42,
  ]) {
    const result = await home.openFile(candidate, { openPath });
    assert.deepEqual(result, { ok: false, reason: "missing" });
    assertPathFree(result, [base, root, outside]);
  }
  assert.deepEqual(
    await home.list(added.id, "0".repeat(16)),
    { ok: false, reason: "missing" },
  );
  assert.deepEqual(
    await home.list(added.id, "not-an-id"),
    { ok: false, reason: "missing" },
  );
});

test("open by id goes through the intake and refuses a changed or missing file", async t => {
  const { base, root } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);
  const listing = await home.list(added.id);
  const zelda = listing.entries.find(entry => entry.name === "Zelda.nes");
  const readme = listing.entries.find(entry => entry.name === "readme.bin");
  const sub = listing.entries.find(entry => entry.name === "Sub");

  const opened = [];
  const openPath = async target => {
    opened.push(target);
    return { ok: true, name: "Zelda.nes", size: 8 };
  };

  const result = await home.openFile(zelda.id, { openPath });
  assert.deepEqual(result, { ok: true });
  assert.deepEqual(opened, [await fsp.realpath(path.join(root, "Zelda.nes"))]);
  assertPathFree(result, [base, root]);

  // The intake's dedupe answer is still a successful open.
  assert.deepEqual(
    await home.openFile(zelda.id, { openPath: async () => ({ deduped: true }) }),
    { ok: true },
  );

  // A folder is navigation, never a game.
  assert.deepEqual(await home.openFile(sub.id, { openPath }), { ok: false, reason: "missing" });

  // An unsupported entry refuses with its own reason.
  assert.deepEqual(
    await home.openFile(readme.id, { openPath }),
    { ok: false, reason: "unsupported" },
  );

  // A changed size is refused before the intake is called again.
  await fsp.writeFile(path.join(root, "Zelda.nes"), Buffer.alloc(9));
  assert.deepEqual(await home.openFile(zelda.id, { openPath }), { ok: false, reason: "changed" });

  await fsp.rm(path.join(root, "Zelda.nes"));
  assert.deepEqual(await home.openFile(zelda.id, { openPath }), { ok: false, reason: "missing" });
});

test("the listing is bounded and says it was truncated", async t => {
  const base = await tempDir(t);
  const root = path.join(base, "many");
  await fsp.mkdir(root, { recursive: true });
  for (let index = 0; index < 12; index += 1) {
    await fsp.writeFile(path.join(root, `game-${String(index).padStart(2, "0")}.nes`), Buffer.alloc(4));
  }
  const home = createHome({ file: path.join(base, HOME_FILE_NAME), maxEntries: 5 });
  const { root: added } = await home.addRoot(root);
  const listing = await home.list(added.id);
  assert.equal(listing.ok, true);
  assert.equal(listing.entries.length, 5);
  assert.equal(listing.truncated, true);
  assert.equal(MAX_ENTRIES, 500);
  assertPathFree(listing, [base, root]);
});

test("removeRoot forgets a root and persists the removal", async t => {
  const { base, root } = await fixture(t);
  const file = path.join(base, HOME_FILE_NAME);
  const home = createHome({ file });
  const { root: added } = await home.addRoot(root);

  assert.deepEqual(home.removeRoot(added.id), { ok: true, roots: [] });
  assert.deepEqual(home.removeRoot(added.id), { ok: false, reason: "missing", roots: [] });
  assert.deepEqual(home.removeRoot("nope"), { ok: false, reason: "missing", roots: [] });
  assert.deepEqual(createHome({ file }).listRoots(), []);
});

test("the directory dialog returns only a chosen string and nothing on cancel", async () => {
  let options = null;
  const chosen = await openDirectoryDialog({
    win: null,
    showOpenDialog: async (win, passed) => {
      options = passed;
      return { canceled: false, filePaths: ["/tmp/games"] };
    },
  });
  assert.equal(chosen, "/tmp/games");
  assert.deepEqual(options.properties, ["openDirectory", "createDirectory", "dontAddToRecent"]);

  const cases = [
    async () => ({ canceled: true, filePaths: [] }),
    async () => ({ canceled: false, filePaths: [] }),
    async () => ({ canceled: false, filePaths: [42] }),
    async () => null,
    async () => {
      throw new Error("dialog failed");
    },
  ];
  for (const showOpenDialog of cases) {
    assert.equal(await openDirectoryDialog({ win: null, showOpenDialog }), null);
  }
  assert.equal(await openDirectoryDialog({}), null);
});

test("the IPC answers only an authorized app frame and every answer is path-free", async t => {
  const { base, root } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);
  await home.list(added.id);

  const ipc = fakeIpc();
  const authorized = { sender: "app-frame" };
  const denied = { sender: "elsewhere" };
  const dialogRoots = [];
  const opened = [];
  const surface = createHomeIpc({
    ipc,
    home,
    getWindow: () => ({ webContents: { send() {} }, isDestroyed: () => false }),
    isAuthorizedEvent: event => event === authorized,
    showDirectoryDialog: async () => dialogRoots.shift() ?? null,
    openPath: async target => {
      opened.push(target);
      return { ok: true };
    },
  });
  t.after(() => surface.dispose());
  for (const channel of [REQUEST_CHANNEL, LIST_CHANNEL, ADD_FOLDER_CHANNEL, REMOVE_ROOT_CHANNEL, OPEN_CHANNEL]) {
    assert.equal(ipc.has(channel), true, `${channel} is registered`);
  }

  // An unauthorized event gets an empty answer and touches nothing.
  assert.deepEqual(await ipc.invoke(REQUEST_CHANNEL, denied), { roots: [] });
  assert.deepEqual(await ipc.invoke(LIST_CHANNEL, denied, { rootId: added.id }), { ok: false, reason: "missing" });
  assert.deepEqual(await ipc.invoke(ADD_FOLDER_CHANNEL, denied), {
    ok: false, reason: "missing", added: false, roots: [],
  });
  assert.deepEqual(await ipc.invoke(REMOVE_ROOT_CHANNEL, denied, { id: added.id }), {
    ok: false, reason: "missing", roots: [],
  });
  assert.deepEqual(await ipc.invoke(OPEN_CHANNEL, denied, { id: "f".repeat(16) }), { ok: false, reason: "missing" });

  // Authorized roots and a listing: names and ids only.
  const roots = await ipc.invoke(REQUEST_CHANNEL, authorized);
  assert.deepEqual(roots, { roots: [added] });
  assertPathFree(roots, [base, root]);

  const listing = await ipc.invoke(LIST_CHANNEL, authorized, { rootId: added.id, folderId: null });
  assert.equal(listing.ok, true);
  assertPathFree(listing, [base, root]);

  // A malformed list payload is refused, not coerced.
  assert.deepEqual(
    await ipc.invoke(LIST_CHANNEL, authorized, { rootId: "nope" }),
    { ok: false, reason: "missing" },
  );
  assert.deepEqual(
    await ipc.invoke(LIST_CHANNEL, authorized, { rootId: added.id, folderId: 42 }),
    { ok: false, reason: "missing" },
  );

  // A cancelled dialog returns the roots unchanged.
  const cancelled = await ipc.invoke(ADD_FOLDER_CHANNEL, authorized);
  assert.deepEqual(cancelled, { ok: true, reason: null, added: false, roots: [added] });
  assertPathFree(cancelled, [base, root]);

  // A duplicate add reports the reason and leaves the roots alone.
  dialogRoots.push(root);
  const duplicate = await ipc.invoke(ADD_FOLDER_CHANNEL, authorized);
  assert.deepEqual(duplicate, { ok: false, reason: "duplicate", added: false, roots: [added] });
  assertPathFree(duplicate, [base, root]);

  // A new folder is added and returned by name and id only.
  const extra = path.join(base, "more-games");
  await fsp.mkdir(extra);
  dialogRoots.push(extra);
  const addedResult = await ipc.invoke(ADD_FOLDER_CHANNEL, authorized);
  assert.equal(addedResult.ok, true);
  assert.equal(addedResult.added, true);
  assert.equal(addedResult.roots.length, 2);
  assertPathFree(addedResult, [base, root, extra]);

  // Open by id reaches the intake with the shell-side path.
  const zelda = listing.entries.find(entry => entry.name === "Zelda.nes");
  assert.deepEqual(await ipc.invoke(OPEN_CHANNEL, authorized, { id: zelda.id }), { ok: true });
  assert.deepEqual(opened, [await fsp.realpath(path.join(root, "Zelda.nes"))]);
  assert.deepEqual(await ipc.invoke(OPEN_CHANNEL, authorized, { id: "f".repeat(16) }), {
    ok: false, reason: "missing",
  });

  // Remove a root by id.
  const removed = await ipc.invoke(REMOVE_ROOT_CHANNEL, authorized, { id: added.id });
  assert.equal(removed.ok, true);
  assert.deepEqual(removed.roots.map(item => item.id).includes(added.id), false);
  assertPathFree(removed, [base, root, extra]);

  surface.dispose();
  assert.equal(ipc.has(OPEN_CHANNEL), false);
});

test("a second add-folder request while the dialog is open returns the roots unchanged", async t => {
  const { base, root } = await fixture(t);
  const home = createHome({ file: path.join(base, HOME_FILE_NAME) });
  const { root: added } = await home.addRoot(root);

  const ipc = fakeIpc();
  const authorized = { sender: "app-frame" };
  let release = null;
  let calls = 0;
  createHomeIpc({
    ipc,
    home,
    getWindow: () => null,
    isAuthorizedEvent: event => event === authorized,
    showDirectoryDialog: () => {
      calls += 1;
      return new Promise(resolve => {
        release = () => resolve(root);
      });
    },
  });

  const first = ipc.invoke(ADD_FOLDER_CHANNEL, authorized);
  const second = await ipc.invoke(ADD_FOLDER_CHANNEL, authorized);
  assert.deepEqual(second, { ok: true, reason: null, added: false, roots: [added] });
  assert.equal(calls, 1);
  release();
  const firstResult = await first;
  assert.equal(firstResult.ok, false);
  assert.equal(firstResult.reason, "duplicate");
});
