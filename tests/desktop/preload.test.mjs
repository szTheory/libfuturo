// SPDX-License-Identifier: Apache-2.0
// The preload's recents surface. A sandboxed preload may require only
// "electron", so its sanitizer is evaluated from source here and pinned: the
// page receives names and ids only, never a path, and an open sends an id only.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const here = path.dirname(fileURLToPath(import.meta.url));
const source = fs.readFileSync(path.join(here, "../../electron/preload.cjs"), "utf8");

function recentsPolicy() {
  const start = source.indexOf("const RECENTS_SYSTEMS =");
  const end = source.indexOf("function dispatchRecents");
  assert.ok(start >= 0 && end > start, "the preload recents block is present");
  const block = source.slice(start, end);
  const context = {};
  vm.createContext(context);
  vm.runInContext(
    `${block}\n;globalThis.__recents = { sanitizeRecents, recentId, RECENTS_MAX };`,
    context,
  );
  return context.__recents;
}

test("the preload recents sanitizer drops paths and invalid entries", () => {
  const { sanitizeRecents } = recentsPolicy();
  const list = [
    { id: "a", name: "Alpha", system: "nes", path: "/secret/alpha.nes" },
    { id: "b", name: "Beta", system: "a78", path: "/secret/beta.a78" },
    { id: "c", name: "Bad", system: "snes" },
    { id: "", name: "Empty id", system: "nes" },
    { id: "d", name: "", system: "nes" },
    null,
    "not an entry",
  ];
  const safe = sanitizeRecents(list);
  // The VM context gives the result its own prototypes; compare plain JSON.
  assert.deepEqual(JSON.parse(JSON.stringify(safe)), [
    { id: "a", name: "Alpha", system: "nes" },
    { id: "b", name: "Beta", system: "a78" },
  ]);
  assert.equal(JSON.stringify(safe).includes("path"), false);
  assert.equal(JSON.stringify(safe).includes("/secret"), false);
  assert.equal(sanitizeRecents("nope").length, 0);
});

test("the preload recents sanitizer caps the list at 50", () => {
  const { sanitizeRecents, RECENTS_MAX } = recentsPolicy();
  const list = Array.from({ length: 51 }, (_, index) => ({
    id: `id-${index}`, name: `Game ${index}`, system: "nes", path: `/secret/${index}.nes`,
  }));
  assert.equal(RECENTS_MAX, 50);
  assert.equal(sanitizeRecents(list).length, RECENTS_MAX);
});

test("the preload accepts only a bounded string id", () => {
  const { recentId } = recentsPolicy();
  assert.equal(recentId({ id: "abc" }), "abc");
  assert.equal(recentId({ id: "" }), null);
  assert.equal(recentId({ id: 42 }), null);
  assert.equal(recentId({ id: "x".repeat(65) }), null);
  assert.equal(recentId(null), null);
});

test("the preload forwards only ids and sanitized lists", () => {
  assert.match(source, /window\.addEventListener\("lf:recents-request"/);
  assert.match(source, /window\.addEventListener\("lf:open-recent"/);
  assert.match(source, /ipcRenderer\.send\(OPEN_RECENT_CHANNEL, \{ id \}\)/);
  assert.match(source, /dispatchRecents\(list\)/);
  assert.match(source, /sanitizeRecents\(list\)/);
});

// The home bridge: one narrow object with five operations. The block is
// evaluated from source so its tables are pinned without a real Electron.
function homePolicy() {
  const start = source.indexOf("const HOME_KINDS =");
  const end = source.indexOf("function installHome");
  assert.ok(start >= 0 && end > start, "the preload home block is present");
  const block = source.slice(start, end);
  const context = {};
  vm.createContext(context);
  vm.runInContext(
    `${block}\n;globalThis.__home = {
      sanitizeHomeRoots,
      sanitizeHomeRootsResult,
      sanitizeHomeListing,
      sanitizeHomeEntry,
      sanitizeHomeStatus,
      homeId,
      HOME_MAX_ENTRIES,
      HOME_MAX_ROOTS,
    };`,
    context,
  );
  return context.__home;
}

test("the preload home bridge exposes exactly the five operations", () => {
  assert.match(source, /contextBridge\.exposeInMainWorld\("lfHome"/);
  assert.match(source, /contextBridge\.exposeInMainWorld\("lfHome", Object\.freeze\(\{\s*roots, list, addFolder, removeRoot, open,/);
  for (const channel of [
    "lf:home-request",
    "lf:home-list",
    "lf:home-add-folder",
    "lf:home-remove-root",
    "lf:home-open",
  ]) {
    assert.match(source, new RegExp(channel));
  }
  assert.match(source, /ipcRenderer\.invoke\(channel, payload\)/);
  // No raw path field is ever constructed or forwarded.
  assert.doesNotMatch(source.slice(source.indexOf("const HOME_KINDS =")), /path:/);
});

test("the preload home id guard accepts only an opaque 16-hex id", () => {
  const { homeId } = homePolicy();
  assert.equal(homeId("0123456789abcdef"), "0123456789abcdef");
  assert.equal(homeId("0123456789ABCDEF"), null);
  assert.equal(homeId("0123456789abcde"), null);
  assert.equal(homeId("0123456789abcdef0"), null);
  assert.equal(homeId("../../etc/passwd"), null);
  assert.equal(homeId(42), null);
  assert.equal(homeId(null), null);
});

test("the preload home roots sanitizer drops paths and caps the list", () => {
  const { sanitizeHomeRoots, sanitizeHomeRootsResult, HOME_MAX_ROOTS } = homePolicy();
  const payload = {
    roots: [
      { id: "a".repeat(16), name: "Games", path: "/secret/Games" },
      { id: "b".repeat(16), name: "Roms", path: "/secret/Roms" },
      { id: "", name: "No id" },
      { id: "c".repeat(16), name: "" },
      null,
    ],
  };
  const safe = sanitizeHomeRoots(payload);
  assert.deepEqual(JSON.parse(JSON.stringify(safe)), {
    roots: [
      { id: "a".repeat(16), name: "Games" },
      { id: "b".repeat(16), name: "Roms" },
    ],
  });
  assert.equal(JSON.stringify(safe).includes("path"), false);
  assert.equal(JSON.stringify(safe).includes("/secret"), false);

  const many = { roots: Array.from({ length: 60 }, (_, index) => ({
    id: index.toString(16).padStart(16, "0"), name: `Root ${index}`, path: `/secret/${index}`,
  })) };
  assert.equal(HOME_MAX_ROOTS, 50);
  assert.equal(sanitizeHomeRoots(many).roots.length, 50);
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeRoots("nope"))), { roots: [] });

  const result = sanitizeHomeRootsResult({ ok: false, reason: "duplicate", added: true, roots: payload.roots, path: "/secret" });
  assert.deepEqual(JSON.parse(JSON.stringify(result)), {
    ok: false,
    reason: "duplicate",
    added: true,
    roots: [
      { id: "a".repeat(16), name: "Games" },
      { id: "b".repeat(16), name: "Roms" },
    ],
  });
  assert.equal(JSON.stringify(result).includes("path"), false);
  const unknownReason = sanitizeHomeRootsResult({ ok: false, reason: "boom", roots: [] });
  assert.equal(unknownReason.reason, null);
});

test("the preload home listing sanitizer rebuilds entries and drops paths", () => {
  const { sanitizeHomeListing, HOME_MAX_ENTRIES } = homePolicy();
  const root = { id: "a".repeat(16), name: "Games" };
  const listing = {
    ok: true,
    root: { ...root, path: "/secret/Games" },
    breadcrumb: [
      { ...root, path: "/secret/Games" },
      { id: "b".repeat(16), name: "NES", path: "/secret/Games/NES" },
      { id: "bad", name: "Bad" },
    ],
    entries: [
      { id: "c".repeat(16), name: "Zelda", kind: "file", system: "nes", supported: true, reason: null, path: "/secret/Games/Zelda.nes" },
      { id: "d".repeat(16), name: "Notes", kind: "file", system: null, supported: false, reason: "unsupported", path: "/secret/Games/notes.txt" },
      { id: "e".repeat(16), name: "Sub", kind: "folder", system: null, supported: true, reason: null, path: "/secret/Games/Sub" },
      { id: "f".repeat(16), name: "Bad kind", kind: "device" },
      { id: "9".repeat(16), name: "Bad system", kind: "file", system: "snes" },
      null,
    ],
    truncated: true,
    path: "/secret/Games",
  };
  const safe = sanitizeHomeListing(listing);
  assert.deepEqual(JSON.parse(JSON.stringify(safe)), {
    ok: true,
    root,
    breadcrumb: [root, { id: "b".repeat(16), name: "NES" }],
    entries: [
      { id: "c".repeat(16), name: "Zelda", kind: "file", system: "nes", supported: true, reason: null },
      { id: "d".repeat(16), name: "Notes", kind: "file", system: null, supported: false, reason: "unsupported" },
      { id: "e".repeat(16), name: "Sub", kind: "folder", system: null, supported: true, reason: null },
      { id: "9".repeat(16), name: "Bad system", kind: "file", system: null, supported: false, reason: null },
    ],
    truncated: true,
  });
  const text = JSON.stringify(safe);
  assert.equal(text.includes("path"), false);
  assert.equal(text.includes("/secret"), false);

  const many = {
    ok: true,
    root,
    breadcrumb: [root],
    entries: Array.from({ length: 600 }, (_, index) => ({
      id: index.toString(16).padStart(16, "0"),
      name: `Game ${index}`,
      kind: "file",
      system: "nes",
      supported: true,
      reason: null,
      path: `/secret/${index}.nes`,
    })),
  };
  assert.equal(HOME_MAX_ENTRIES, 500);
  assert.equal(sanitizeHomeListing(many).entries.length, 500);

  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeListing({ ok: false, reason: "missing", path: "/secret" }))), {
    ok: false,
    reason: "missing",
  });
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeListing({ ok: false, reason: "boom" }))), {
    ok: false,
    reason: "missing",
  });
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeListing(null))), { ok: false, reason: "missing" });
});

test("the preload home status sanitizer carries an enum reason only", () => {
  const { sanitizeHomeStatus } = homePolicy();
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeStatus({ ok: true }))), { ok: true, reason: null });
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeStatus({ ok: false, reason: "changed", path: "/secret" }))), {
    ok: false,
    reason: "changed",
  });
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeStatus({ ok: false, reason: "boom" }))), {
    ok: false,
    reason: "missing",
  });
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeHomeStatus(null))), { ok: false, reason: "missing" });
});


// Host contract (docs/player-host-contract.md). The surface is a fixed list,
// and every field is rebuilt, so a host command or page event can never smuggle
// a path or an unknown name across the bridge.
function hostPolicy() {
  const start = source.indexOf("const CONTRACT_VERSION = 1;");
  const end = source.indexOf("ipcRenderer.on(PAGEHIDE_CHANNEL");
  assert.ok(start >= 0 && end > start, "the preload host-contract block is present");
  const context = {};
  vm.createContext(context);
  vm.runInContext(
    `${source.slice(start, end)}\n;globalThis.__host = { sanitizeCommand, sanitizeHostEvent };`,
    context,
  );
  return context.__host;
}

test("the host command sanitizer accepts only the fixed surface", () => {
  const { sanitizeCommand } = hostPolicy();
  const ok = { contractVersion: 1, id: "c1", command: "save-state", idempotencyKey: "k1" };
  assert.deepEqual(JSON.parse(JSON.stringify(sanitizeCommand(ok))), ok);
  assert.equal(sanitizeCommand({ ...ok, contractVersion: 2 }), null);
  assert.equal(sanitizeCommand({ ...ok, command: "delete-everything" }), null);
  assert.equal(sanitizeCommand({ ...ok, id: "x".repeat(129) }), null);
  assert.equal(sanitizeCommand({ ...ok, args: { path: "/secret" } }).args, undefined);
});

test("the host event sanitizer rebuilds the payload field by field", () => {
  const { sanitizeHostEvent } = hostPolicy();
  const event = sanitizeHostEvent({
    contractVersion: 1,
    type: "capabilities",
    capabilities: { loaded: true, paused: true, saveStates: false, path: "/secret" },
    identity: { contentSha256: "a".repeat(64), size: 40960, system: "nes", path: "/secret/x.nes" },
    extra: "dropped",
  });
  assert.deepEqual(JSON.parse(JSON.stringify(event)), {
    contractVersion: 1,
    type: "capabilities",
    capabilities: {
      loaded: true, paused: true, saves: false, saveStates: false, regions: false, saveKey: false,
    },
    identity: { contentSha256: "a".repeat(64), size: 40960, system: "nes" },
  });
  assert.equal(sanitizeHostEvent({ contractVersion: 1, type: "rm-rf" }), null);
  assert.equal(sanitizeHostEvent({ contractVersion: 1, type: "reply", id: "x", ok: false, code: "unsupported" }).code, "unsupported");
  assert.equal(sanitizeHostEvent({ contractVersion: 1, type: "reply", id: "x", identity: { contentSha256: "nope" } }).identity, undefined);
});
