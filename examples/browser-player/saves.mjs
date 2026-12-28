// SPDX-License-Identifier: Apache-2.0
// Battery-save rules, the default IndexedDB store, the read-only legacy row
// reader and the import checks. Named exports only: the player injects a store
// so a host (for example Playstead) can replace IndexedDB without changing the
// rules.
//
// The store interface is exactly read(key), write(key, record, expectedRevision)
// and delete(key, revision); the revision token is opaque to this module.

export const SAVE_DATABASE = "libfuturo-saves";
export const SAVE_DATABASE_VERSION = 1;
export const SAVE_STORE = "saves";
export const LEGACY_DATABASE = "libfuturo-battery-saves";
export const LEGACY_STORE = "saves";
export const HISTORY_DEPTH = 5;
// saveFormat is the core's media identity verbatim (D-02). A media layout change
// mints a new -v2 string; only these exact identities are accepted per system.
export const ACCEPTED_FORMATS = {
  a78: ["muhtari-battery-v1"],
  md: ["genewhip-sram8k-v1"],
  nes: ["nesturbator-save-ram-v1"],
  sms: ["cogmaster-sms-sega-sram-v1"], gg: ["cogmaster-gg-sega-eeprom-v1"],
  ngpc: ["geosatchel-ngpc-save-v1"],
  gb: ["gabbaboy-dmg-mbc1-battery-v1", "gabbaboy-dmg-mbc5-battery-v1",
    "gabbaboy-dmg-mbc2-battery-v1", "gabbaboy-dmg-mbc3-battery-v1", "gabbaboy-dmg-mbc3-rtc-v1"],
  gbc: ["gabbaboy-cgb-mbc1-battery-v1", "gabbaboy-cgb-mbc5-battery-v1",
    "gabbaboy-cgb-mbc2-battery-v1", "gabbaboy-cgb-mbc3-battery-v1", "gabbaboy-cgb-mbc3-rtc-v1"],
};

const SAVE_KEY_PATH = ["namespace", "contentSha256", "kind", "slot"];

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

export function bytesEqual(left, right) {
  if (!(left instanceof Uint8Array) || !(right instanceof Uint8Array)) return false;
  if (left.length !== right.length) return false;
  for (let index = 0; index < left.length; index += 1) {
    if (left[index] !== right[index]) return false;
  }
  return true;
}

function payloadBytes(value) {
  if (value instanceof Uint8Array) return value;
  if (value instanceof ArrayBuffer) return new Uint8Array(value);
  return null;
}

// The flat four-field key: bare hex content hash, battery, slot 0 (D-01).
export function saveKey(namespace, contentSha256) {
  return { namespace, contentSha256, kind: "battery", slot: "0" };
}

// A GeoSatchel save is "GSSV", uint32le version 1, flags (bit 0: the console
// state is valid) and the flash length, then the console state, then the whole
// flash cartridge. The console state holds the console's own settings and
// clock, so it is the same machine whichever cartridge wrote it.
const NGPC_HEADER_BYTES = 16;
const NGPC_CONSOLE_BYTES = 16739;
export const NGPC_CONSOLE_SAVE_BYTES = NGPC_HEADER_BYTES + NGPC_CONSOLE_BYTES;
export const NGPC_CONSOLE_FORMAT = "geosatchel-ngpc-console-v1";

// The newest console state of one Color BIOS, keyed by the BIOS digest.
export function consoleKey(namespace, biosSha256) {
  return { namespace, contentSha256: biosSha256, kind: "console", slot: "0" };
}

// The header and console state of a save, or null when it carries no console
// state or is not a version this player knows.
export function ngpcConsole(save) {
  if (!(save instanceof Uint8Array) || save.length < NGPC_CONSOLE_SAVE_BYTES ||
      String.fromCharCode(...save.subarray(0, 4)) !== "GSSV") {
    return null;
  }
  const view = new DataView(save.buffer, save.byteOffset, NGPC_HEADER_BYTES);
  if (view.getUint32(4, true) !== 1 || (view.getUint32(8, true) & 1) === 0) return null;
  return save.slice(0, NGPC_CONSOLE_SAVE_BYTES);
}

// A first save for a cartridge that has none: the stored console state with
// this cartridge as its flash, so the console skips first-time setup.
export function ngpcSeed(console_, cartridge) {
  const state = ngpcConsole(console_);
  if (!state || !(cartridge instanceof Uint8Array) || cartridge.length === 0) return null;
  const seed = new Uint8Array(NGPC_CONSOLE_SAVE_BYTES + cartridge.length);
  seed.set(state);
  new DataView(seed.buffer).setUint32(12, cartridge.length, true);
  seed.set(cartridge, NGPC_CONSOLE_SAVE_BYTES);
  return seed;
}

// Different games (different content hashes) never share a write lock.
export function saveLockName(key) {
  return `libfuturo-save:${key.namespace}:${key.contentSha256}:${key.kind}:${key.slot}`;
}

// Compatibility validation (D-02). Provenance is deliberately not compared.
// Each refusal names its own reason and writes nothing.
export async function validateRecord(record, key, { liveExtentBytes, acceptedFormats } = {}) {
  if (!record || typeof record !== "object" ||
      record.namespace !== key.namespace ||
      record.contentSha256 !== key.contentSha256 ||
      record.kind !== "battery" || record.slot !== "0" ||
      key.kind !== "battery" || key.slot !== "0" ||
      !/^[0-9a-f]{64}$/.test(record.contentSha256)) {
    return { ok: false, reason: "key" };
  }
  if (!Array.isArray(acceptedFormats) || !acceptedFormats.includes(record.saveFormat)) {
    return { ok: false, reason: "format" };
  }
  if (!Number.isSafeInteger(liveExtentBytes) || liveExtentBytes <= 0 ||
      record.extentBytes !== liveExtentBytes) {
    return { ok: false, reason: "extent" };
  }
  const payload = payloadBytes(record.payload);
  if (!(record.payload instanceof Uint8Array) || payload === null ||
      payload.length !== liveExtentBytes) {
    return { ok: false, reason: "payload" };
  }
  if (typeof record.payloadDigest !== "string" ||
      (await sha256Hex(payload)) !== record.payloadDigest) {
    return { ok: false, reason: "digest" };
  }
  return { ok: true };
}

function snapshot(record) {
  return {
    revision: record.revision,
    payload: Uint8Array.from(record.payload),
    payloadDigest: record.payloadDigest,
    extentBytes: record.extentBytes,
    saveFormat: record.saveFormat,
    committedAt: record.committedAt,
    provenance: { ...(record.provenance ?? {}) },
  };
}

// A first record: a fresh opaque revision, a copied payload and an empty history.
export async function createSaveRecord({
  key, payload, saveFormat, extentBytes, provenance = {}, committedAt,
}) {
  const bytes = Uint8Array.from(payload);
  return {
    namespace: key.namespace,
    contentSha256: key.contentSha256,
    kind: key.kind,
    slot: key.slot,
    revision: globalThis.crypto.randomUUID(),
    saveFormat,
    extentBytes,
    payload: bytes,
    payloadDigest: await sha256Hex(bytes),
    committedAt: committedAt ?? new Date().toISOString(),
    provenance: { ...provenance },
    history: [],
  };
}

// Carries the earlier copies forward, newest first. The previous current copy is
// snapshotted without its own history, so arrays never nest. At most five
// earlier copies survive beside the new current copy (six payloads in total).
export function commitRecord(previous, next) {
  const carried = previous
    ? [snapshot(previous), ...(previous.history ?? []).map(snapshot)]
    : [];
  next.history = carried.slice(0, HISTORY_DEPTH);
  return next;
}

export function historyOf(record) {
  return Array.isArray(record?.history) ? record.history : [];
}

export function historyPayload(record, revision) {
  return historyOf(record).find(entry => entry?.revision === revision) ?? null;
}

// Export/import size and no-op checks. This never writes.
export function inspectImportBytes(bytes, { liveExtentBytes, currentPayload } = {}) {
  const payload = payloadBytes(bytes);
  if (!Number.isSafeInteger(liveExtentBytes) || liveExtentBytes <= 0 ||
      payload === null || payload.length !== liveExtentBytes) {
    return { ok: false, reason: "size" };
  }
  return { ok: true, unchanged: bytesEqual(payload, currentPayload) };
}

// A chosen file is checked by its declared size before it is read, so an
// accidental multi-gigabyte file is refused without buffering it (WR-03).
export function importSizeMatches(fileSize, liveExtentBytes) {
  return Number.isSafeInteger(fileSize) && fileSize >= 0 &&
    Number.isSafeInteger(liveExtentBytes) && liveExtentBytes > 0 &&
    fileSize === liveExtentBytes;
}

function keyId(key) {
  return [key.namespace, key.contentSha256, key.kind, key.slot];
}

function sameProvenance(left, right) {
  if (!left || typeof left !== "object" || !right || typeof right !== "object") return false;
  const keys = Object.keys(left);
  if (keys.length !== Object.keys(right).length) return false;
  return keys.every(key => Object.hasOwn(right, key) && left[key] === right[key]);
}

function sameHistory(left, right) {
  if (!Array.isArray(left) || !Array.isArray(right) || left.length !== right.length) {
    return false;
  }
  return left.every((entry, index) => {
    const other = right[index];
    return Boolean(entry) && Boolean(other) &&
      entry.revision === other.revision &&
      entry.payloadDigest === other.payloadDigest &&
      entry.extentBytes === other.extentBytes &&
      entry.saveFormat === other.saveFormat &&
      entry.committedAt === other.committedAt &&
      sameProvenance(entry.provenance, other.provenance) &&
      entry.payload instanceof Uint8Array && other.payload instanceof Uint8Array &&
      bytesEqual(entry.payload, other.payload);
  });
}

// The readback must carry the whole record, not just the current payload: a
// store that dropped the format or history would make the next load refuse
// the row, which this check is meant to catch (WR-08).
function sameRecord(left, right) {
  if (!left || !right) return false;
  if (left.revision !== right.revision ||
      left.namespace !== right.namespace ||
      left.contentSha256 !== right.contentSha256 ||
      left.kind !== right.kind ||
      left.slot !== right.slot ||
      left.saveFormat !== right.saveFormat ||
      left.extentBytes !== right.extentBytes ||
      left.payloadDigest !== right.payloadDigest ||
      left.committedAt !== right.committedAt ||
      typeof left.payloadDigest !== "string" ||
      !(left.payload instanceof Uint8Array) ||
      !(right.payload instanceof Uint8Array)) return false;
  return sameProvenance(left.provenance, right.provenance) &&
    sameHistory(left.history, right.history) &&
    bytesEqual(left.payload, right.payload);
}

// The default store. Every operation opens a short-lived connection, so a
// blocked versionchange from another tab is visible and closable; the database
// is never deleted or recreated to get past a block.
export function createIndexedDbStore({ indexedDB, namespace = "libfuturo" } = {}) {
  function openDatabase() {
    if (!indexedDB || typeof indexedDB.open !== "function") {
      return Promise.reject(unavailable("IndexedDB is unavailable"));
    }
    return new Promise((resolve, reject) => {
      let abandoned = false;
      let request;
      try {
        request = indexedDB.open(SAVE_DATABASE, SAVE_DATABASE_VERSION);
      } catch (error) {
        reject(unavailable("IndexedDB could not be opened", error));
        return;
      }
      request.onupgradeneeded = () => {
        const database = request.result;
        if (!database.objectStoreNames.contains(SAVE_STORE)) {
          database.createObjectStore(SAVE_STORE, { keyPath: SAVE_KEY_PATH });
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
      const transaction = database.transaction(SAVE_STORE, "readonly");
      const done = transactionDone(transaction);
      try {
        const record = await requestValue(transaction.objectStore(SAVE_STORE).get(keyId(key)));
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

  async function write(key, record, expectedRevision) {
    if (!record || typeof record.revision !== "string") {
      throw Object.assign(new Error("no save record to write"), { code: "refused" });
    }
    const database = await openDatabase();
    try {
      const transaction = database.transaction(SAVE_STORE, "readwrite");
      const done = transactionDone(transaction);
      const objectStore = transaction.objectStore(SAVE_STORE);
      try {
        const current = await requestValue(objectStore.get(keyId(key)));
        const actualRevision = current?.revision ?? null;
        if (actualRevision !== (expectedRevision ?? null)) {
          try { transaction.abort(); } catch { /* already finished */ }
          await done.catch(() => {});
          throw Object.assign(
            new Error("save revision changed in another session"),
            { code: "conflict" },
          );
        }
        await requestValue(objectStore.put(record));
        await done; // the commit signal, not request success
      } catch (error) {
        try { transaction.abort(); } catch { /* already finished */ }
        await done.catch(() => {});
        throw error;
      }
    } finally {
      database.close();
    }
    let readback;
    try {
      readback = await read(key);
    } catch (error) {
      throw Object.assign(
        new Error("save committed but exact readback failed"),
        { code: "uncertain", cause: error },
      );
    }
    if (!sameRecord(record, readback)) {
      throw Object.assign(
        new Error("save committed but exact readback differed"),
        { code: "uncertain" },
      );
    }
    return { status: "saved", revision: record.revision };
  }

  async function remove(key, revision) {
    const database = await openDatabase();
    try {
      const transaction = database.transaction(SAVE_STORE, "readwrite");
      const done = transactionDone(transaction);
      const objectStore = transaction.objectStore(SAVE_STORE);
      try {
        const current = await requestValue(objectStore.get(keyId(key)));
        if (!current || current.revision !== revision) {
          try { transaction.abort(); } catch { /* already finished */ }
          await done.catch(() => {});
          throw Object.assign(
            new Error("stored save changed in another session"),
            { code: "conflict" },
          );
        }
        await requestValue(objectStore.delete(keyId(key)));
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

  return { read, write, delete: remove, namespace };
}

function openLegacy(indexedDB, mayCreate) {
  return new Promise((resolve, reject) => {
    let settled = false;
    const fail = error => {
      if (settled) return;
      settled = true;
      reject(error ?? unavailable("the legacy database could not be read"));
    };
    let request;
    try {
      request = indexedDB.open(LEGACY_DATABASE);
    } catch (error) {
      fail(error);
      return;
    }
    request.onupgradeneeded = () => {
      // Reaching an upgrade means the database does not exist. D-05 forbids
      // creating it, so abort the upgrade rather than letting it land.
      if (mayCreate) return;
      try { request.transaction?.abort?.(); } catch { /* no upgrade transaction */ }
      try { request.result?.close?.(); } catch { /* not open yet */ }
      fail(unavailable("the legacy database does not exist"));
    };
    request.onsuccess = () => {
      if (settled) {
        request.result?.close?.();
        return;
      }
      settled = true;
      resolve(request.result);
    };
    request.onerror = () => fail(request.error);
    request.onblocked = () => fail(unavailable("the legacy database open was blocked"));
  });
}

// D-05: read the one known old row without ever creating, modifying or deleting
// the old database. A candidate is returned only for an exact old-format row.
export async function readLegacyRecord({ indexedDB, contentSha256 } = {}) {
  if (!indexedDB || typeof indexedDB.open !== "function" || typeof contentSha256 !== "string") {
    return null;
  }
  let listed = null;
  if (typeof indexedDB.databases === "function") {
    try {
      listed = await indexedDB.databases();
    } catch {
      listed = null;
    }
    if (Array.isArray(listed) && !listed.some(database => database?.name === LEGACY_DATABASE)) {
      return null; // absent: never open it, or the open would create it
    }
  }
  let database;
  try {
    database = await openLegacy(indexedDB, false);
  } catch {
    return null;
  }
  try {
    const transaction = database.transaction(LEGACY_STORE, "readonly");
    const done = transactionDone(transaction);
    let row;
    try {
      row = await requestValue(
        transaction.objectStore(LEGACY_STORE).get(`sha256:${contentSha256}`));
      await done;
    } catch {
      try { transaction.abort(); } catch { /* already finished */ }
      await done.catch(() => {});
      return null;
    }
    const identity = row?.identity ?? {};
    const payload = payloadBytes(row?.payload);
    if (!row || row.contentDigest !== `sha256:${contentSha256}` ||
        identity.contentDigest !== row.contentDigest ||
        identity.coreId !== "muhtari" ||
        identity.mediaIdentity !== "muhtari-battery-v1" ||
        identity.mediaExtentBytes !== 34816 ||
        row.envelopeVersion !== 1 ||
        typeof row.payloadDigest !== "string" ||
        payload === null || payload.length !== 34816) {
      return null;
    }
    if ((await sha256Hex(payload)) !== row.payloadDigest) return null;
    return {
      payload: Uint8Array.from(payload),
      payloadDigest: row.payloadDigest,
      saveFormat: "muhtari-battery-v1",
      extentBytes: 34816,
      provenance: { legacy: true },
    };
  } finally {
    try { database.close(); } catch { /* already closed */ }
  }
}

// One writer per game. The returned release() ends the held callback, which is
// what lets the browser hand the lock to another tab. A host without Web Locks
// resolves { unavailable: true }, which is not the same as a held lock (null).
export function holdSaveLock(name) {
  const locks = globalThis.navigator?.locks;
  if (!locks || typeof locks.request !== "function") {
    return Promise.resolve({ unavailable: true });
  }
  return new Promise(resolve => {
    let ended = false;
    let finish;
    const held = new Promise(done => { finish = done; });
    const release = () => {
      if (ended) return;
      ended = true;
      finish();
    };
    let request;
    try {
      request = locks.request(name, { mode: "exclusive", ifAvailable: true }, lock => {
        if (!lock) {
          resolve(null);
          return undefined;
        }
        resolve({ release });
        return held;
      });
    } catch {
      resolve({ unavailable: true });
      return;
    }
    Promise.resolve(request).catch(() => resolve({ unavailable: true }));
  });
}
