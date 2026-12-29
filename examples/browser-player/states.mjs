// SPDX-License-Identifier: Apache-2.0
// Save-state storage and identity rules. A state is explicit, per game, and
// bound to the build and profile that captured it. The player chooses when to
// restore it. It never replaces the game's own save. Named exports only: the page
// injects a store, so a host can replace IndexedDB without changing the rules.
//
// The store interface is exactly list(identity), read(key), write(record) and
// delete(key). A record carries the live identity beside its bytes, so a restore
// can refuse a foreign game, build or profile before the machine is touched.

export const STATE_DATABASE = "libfuturo-states";
export const STATE_DATABASE_VERSION = 1;
export const STATE_STORE = "states";
// The bridge and the protocol carry the same 8 MiB bound.
export const STATE_MAX_BYTES = 8 * 1024 * 1024;
// Five manual slots plus a reserved automatic state. Replacing a manual
// state requires the exact previous slot identifier.
export const STATE_MAX_COUNT = 5;

const STATE_KEY_PATH = [
  "namespace", "contentSha256", "buildId", "profileId", "configurationId", "slot",
];

function unavailable(message, cause) {
  return Object.assign(new Error(message), { code: "unavailable", cause });
}

function requestValue(request) {
  return new Promise((resolve, reject) => {
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error ?? new Error("IndexedDB request failed"));
  });
}

function transactionDone(transaction) {
  return new Promise((resolve, reject) => {
    transaction.oncomplete = () => resolve();
    transaction.onabort = () => reject(transaction.error ?? new Error("IndexedDB transaction aborted"));
    transaction.onerror = () => reject(transaction.error ?? new Error("IndexedDB transaction failed"));
  });
}

export function toHex(bytes) {
  return Array.from(bytes, value => value.toString(16).padStart(2, "0")).join("");
}

export async function sha256Hex(bytes) {
  const digest = await globalThis.crypto.subtle.digest("SHA-256", bytes);
  return toHex(new Uint8Array(digest));
}

function payloadBytes(value) {
  if (value instanceof Uint8Array) return value;
  if (value instanceof ArrayBuffer) return new Uint8Array(value);
  return null;
}

// The key names the exact game, build and profile, plus a random slot. Two
// captures of one game never collide; a foreign build never shares a key. It is
// an array because the store's keyPath is the same six fields in this order.
export function stateKey(identity, slot) {
  return [
    identity.namespace,
    identity.contentSha256,
    identity.buildId,
    identity.profileId,
    identity.configurationId,
    slot,
  ];
}

// A record is created from the live identity and a captured snapshot. The bytes
// are copied and digested, so a later mutation of the caller's array cannot
// change what was stored.
export async function createStateRecord({ identity, bytes, capturedAt } = {}) {
  if (!(bytes instanceof Uint8Array) || bytes.length === 0) {
    throw Object.assign(new Error("no state to store"), { code: "refused" });
  }
  if (bytes.length > STATE_MAX_BYTES) {
    throw Object.assign(new Error("the state is too large to store"), { code: "limit" });
  }
  const copy = Uint8Array.from(bytes);
  return {
    namespace: identity.namespace,
    contentSha256: identity.contentSha256,
    system: identity.system,
    buildId: identity.buildId,
    profileId: identity.profileId,
    configurationId: identity.configurationId,
    slot: globalThis.crypto.randomUUID(),
    capturedAt: capturedAt ?? new Date().toISOString(),
    extentBytes: copy.length,
    bytes: copy,
    digest: await sha256Hex(copy),
  };
}

// The synchronous identity verdict a list can show without hashing every row.
// It names the first mismatch so the page can say what differs.
const CARRIED_SYSTEMS = ["nes", "a78"];
// Nesturbator 0.1.38 wrote native format 13. The layout of every board it could
// run is the same in format 16; only the version number and checksum differ.
const NES_0_1_38 = "nesturbator-19556cf174d65aee0793b61d188b3ae3e6a25ba3";
// Offsets in the adapter snapshot headers (src/*_adapter.c).
const SNAPSHOT_HEADER = {
  388: { mustMatch: [[0, 32], [36, 4], [188, 128], [356, 8]] }, // Nesturbator
  416: { mustMatch: [[0, 108], [188, 128], [356, 8], [412, 4]] }, // Muhtari
};

const u32 = (bytes, at) => new DataView(bytes.buffer, bytes.byteOffset).getUint32(at, true);

function crc32(bytes, skipFrom, skipLength) {
  let crc = 0xffffffff;
  for (let index = 0; index < bytes.length; index++) {
    if (index >= skipFrom && index < skipFrom + skipLength) continue;
    crc ^= bytes[index];
    for (let bit = 0; bit < 8; bit++) crc = (crc >>> 1) ^ (0xedb88320 & -(crc & 1));
  }
  return (crc ^ 0xffffffff) >>> 0;
}

// Restamp a snapshot from an earlier build with the running build's identity,
// taken from a snapshot of the same game captured now. Null when the two are not
// the same game, profile and compatible core.
export async function migrateState(old, current) {
  if (!(old instanceof Uint8Array) || !(current instanceof Uint8Array)
      || old.length !== current.length || old.length < 388) return null;
  const headerBytes = u32(current, 12);
  const layout = SNAPSHOT_HEADER[headerBytes];
  if (!layout || u32(old, 12) !== headerBytes) return null;
  const same = (from, length) =>
    old.subarray(from, from + length).every((byte, index) => byte === current[from + index]);
  if (!layout.mustMatch.every(([from, length]) => same(from, length))) return null;
  const out = Uint8Array.from(old);
  if (headerBytes === 388) {
    if (!same(44, 64)) { // another core build
      const core = new TextDecoder().decode(old.subarray(44, 108)).replace(/\0+$/, "");
      if (core !== NES_0_1_38 || u32(old, 32) !== 13 || u32(current, 32) !== 16) return null;
    } else if (!same(32, 4) || !same(40, 4)) return null;
    out.set(current.subarray(32, 36), 32);
    out.set(current.subarray(40, 188), 40);
    // The native state follows: version at 8, checksum at 28.
    const native = out.subarray(headerBytes);
    const nativeView = new DataView(out.buffer, headerBytes);
    nativeView.setUint16(8, u32(current, 32), true);
    nativeView.setUint32(28, crc32(native, 28, 4), true);
  } else {
    out.set(current.subarray(108, 188), 108);
    out.fill(0, 380, 412);
    const digest = await globalThis.crypto.subtle.digest("SHA-256", out.slice(0, headerBytes));
    out.set(new Uint8Array(digest), 380);
  }
  return out;
}

// Restore a stored state, carrying it over from an earlier build if the running
// core refuses it as it is. A refused restore leaves the game untouched.
export async function restoreAcrossBuilds(player, bytes) {
  const direct = await player.restoreState(bytes);
  if (direct?.ok) return direct;
  const current = await player.captureState();
  if (!current?.ok) return direct;
  const carried = await migrateState(bytes, current.bytes);
  return carried ? player.restoreState(carried) : direct;
}

export function stateCompatibility(record, identity) {
  if (!record || typeof record !== "object" || !identity) {
    return { ok: false, reason: "payload" };
  }
  if (record.namespace !== identity.namespace
      || record.contentSha256 !== identity.contentSha256
      || record.system !== identity.system) {
    return { ok: false, reason: "game" };
  }
  // NES and Atari 7800 states made by another build are offered: the snapshot
  // names its core, and restoreAcrossBuilds decides from the bytes.
  const otherProfile = record.profileId !== identity.profileId
    || record.configurationId !== identity.configurationId;
  if (record.buildId !== identity.buildId
      && (otherProfile || !CARRIED_SYSTEMS.includes(record.system))) {
    return { ok: false, reason: "build" };
  }
  if (otherProfile) {
    return { ok: false, reason: "profile" };
  }
  if (!Number.isInteger(record.extentBytes) || record.extentBytes <= 0
      || record.extentBytes > STATE_MAX_BYTES) {
    return { ok: false, reason: "extent" };
  }
  const bytes = payloadBytes(record.bytes);
  if (!(record.bytes instanceof Uint8Array) || bytes === null
      || bytes.length !== record.extentBytes) {
    return { ok: false, reason: "payload" };
  }
  if (typeof record.digest !== "string") {
    return { ok: false, reason: "digest" };
  }
  return { ok: true };
}

// The full verdict adds the digest, so a corrupted stored state is refused
// rather than restored. It never writes.
export async function validateStateRecord(record, identity) {
  const shape = stateCompatibility(record, identity);
  if (!shape.ok) return shape;
  if ((await sha256Hex(record.bytes)) !== record.digest) {
    return { ok: false, reason: "digest" };
  }
  return { ok: true };
}

export function stateSummary(record) {
  return {
    slot: record.slot,
    capturedAt: record.capturedAt,
    extentBytes: record.extentBytes,
  };
}

function sameGame(record, identity) {
  return record?.namespace === identity.namespace
    && record?.contentSha256 === identity.contentSha256;
}

function newestFirst(left, right) {
  return String(right.capturedAt).localeCompare(String(left.capturedAt));
}

// The default store. Every operation opens a short-lived connection; the
// database is never deleted or recreated to get past a blocked upgrade.
export function createIndexedDbStateStore({
  indexedDB = globalThis.indexedDB,
  namespace = "libfuturo",
} = {}) {
  function openDatabase() {
    if (!indexedDB || typeof indexedDB.open !== "function") {
      return Promise.reject(unavailable("IndexedDB is unavailable"));
    }
    return new Promise((resolve, reject) => {
      let abandoned = false;
      let request;
      try {
        request = indexedDB.open(STATE_DATABASE, STATE_DATABASE_VERSION);
      } catch (error) {
        reject(unavailable("IndexedDB could not be opened", error));
        return;
      }
      request.onupgradeneeded = () => {
        const database = request.result;
        if (!database.objectStoreNames.contains(STATE_STORE)) {
          database.createObjectStore(STATE_STORE, { keyPath: STATE_KEY_PATH });
        }
      };
      request.onsuccess = () => {
        const database = request.result;
        if (abandoned) {
          database?.close?.();
          return;
        }
        if (typeof database?.addEventListener === "function") {
          database.addEventListener("versionchange", () => {
            try { database.close(); } catch { /* already closed */ }
          });
        }
        resolve(database);
      };
      request.onerror = () => {
        abandoned = true;
        reject(unavailable("IndexedDB could not be opened", request.error));
      };
      request.onblocked = () => {
        abandoned = true;
        reject(unavailable("IndexedDB open was blocked"));
      };
    });
  }

  async function read(key) {
    const database = await openDatabase();
    try {
      const transaction = database.transaction(STATE_STORE, "readonly");
      const done = transactionDone(transaction);
      try {
        const record = await requestValue(transaction.objectStore(STATE_STORE).get(key));
        await done;
        return record ?? null;
      } catch (error) {
        try { transaction.abort(); } catch { /* already finished */ }
        await done.catch(() => {});
        throw error;
      }
    } finally {
      database.close();
    }
  }

  async function readRecords() {
    const database = await openDatabase();
    try {
      const transaction = database.transaction(STATE_STORE, "readonly");
      const done = transactionDone(transaction);
      let records;
      try {
        records = await requestValue(transaction.objectStore(STATE_STORE).getAll());
        await done;
      } catch (error) {
        try { transaction.abort(); } catch { /* already finished */ }
        await done.catch(() => {});
        throw error;
      }
      return Array.isArray(records) ? records : [];
    } finally {
      database.close();
    }
  }

  async function list(identity) {
    return (await readRecords()).filter(record => sameGame(record, identity)).sort(newestFirst);
  }

  // Return only the newest preview for each recent game. A legacy state can
  // still advertise its presence without a picture.
  async function recentPreviews(items, { highlights = false } = {}) {
    const records = (await readRecords()).sort(newestFirst);
    return items.map(item => {
      if (!item.contentSha256) return null;
      const matches = records.filter(entry => entry?.namespace === namespace &&
        entry.contentSha256 === item.contentSha256 && entry.system === item.system);
      if (!matches.length) return null;
      const result = { preview: matches[0].preview };
      if (highlights) result.highlights = matches.slice(0, 5).map(entry => entry.preview);
      return result;
    });
  }

  async function removeKey(objectStore, key) {
    await requestValue(objectStore.delete(key));
  }

  // Replacements must name the exact revision the player confirmed. Check
  // inside the write transaction so another window cannot race the prompt.
  async function write(record, { replaceSlot } = {}) {
    if (!record || typeof record.slot !== "string") {
      throw Object.assign(new Error("no state record to write"), { code: "refused" });
    }
    const identity = {
      namespace: record.namespace,
      contentSha256: record.contentSha256,
      buildId: record.buildId,
      profileId: record.profileId,
      configurationId: record.configurationId,
    };
    const database = await openDatabase();
    try {
      const transaction = database.transaction(STATE_STORE, "readwrite");
      const done = transactionDone(transaction);
      const objectStore = transaction.objectStore(STATE_STORE);
      try {
        const records = await requestValue(objectStore.getAll());
        const same = (Array.isArray(records) ? records : [])
          .filter(entry => sameGame(entry, identity))
          .sort(newestFirst);
        const retained = same.filter(entry => entry.slot !== "auto");
        if (record.slot === "auto") {
          for (const entry of same) {
            if (entry.slot === "auto" && entry.buildId !== record.buildId
                && entry.profileId === record.profileId && entry.configurationId === record.configurationId) {
              await removeKey(objectStore, stateKey(entry, entry.slot));
            }
          }
          await requestValue(objectStore.put(record));
          await done;
          return { saved: true, slot: record.slot };
        }
        if (replaceSlot !== undefined) {
          const index = retained.findIndex(entry => entry.slot === replaceSlot);
          if (index < 0) throw Object.assign(new Error("The selected state changed"), { code: "conflict" });
          const [previous] = retained.splice(index, 1);
          record.position = previous.position;
          await removeKey(objectStore, stateKey(previous, previous.slot));
        }
        if (retained.length >= STATE_MAX_COUNT) {
          throw Object.assign(new Error("All manual slots are occupied"), { code: "full" });
        }
        retained.unshift(record);
        const free = new Set(Array.from({ length: STATE_MAX_COUNT }, (_, index) => index + 1));
        const unnumbered = [];
        for (const entry of retained) {
          if (!free.delete(entry.position)) unnumbered.push(entry);
        }
        // Preserve existing positions, including across deletion. Assign old
        // records and new captures inside the same transaction.
        for (const entry of unnumbered.reverse()) {
          entry.position = free.values().next().value;
          free.delete(entry.position);
          await requestValue(objectStore.put(entry));
        }
        if (!unnumbered.includes(record)) await requestValue(objectStore.put(record));
        await done;
      } catch (error) {
        try { transaction.abort(); } catch { /* already finished */ }
        await done.catch(() => {});
        throw error;
      }
    } finally {
      database.close();
    }
    return { saved: true, slot: record.slot };
  }

  async function remove(key) {
    const database = await openDatabase();
    try {
      const transaction = database.transaction(STATE_STORE, "readwrite");
      const done = transactionDone(transaction);
      try {
        await requestValue(transaction.objectStore(STATE_STORE).delete(key));
        await done;
      } catch (error) {
        try { transaction.abort(); } catch { /* already finished */ }
        await done.catch(() => {});
        throw error;
      }
    } finally {
      database.close();
    }
    return { deleted: true };
  }

  return { list, read, write, delete: remove, namespace, recentPreviews };
}
