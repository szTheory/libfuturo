// SPDX-License-Identifier: Apache-2.0
// Save-state storage and identity rules. A state is explicit, per game, and
// bound to the build and profile that captured it. It is never auto-loaded and
// it never replaces or mutates the game's own save. Named exports only: the page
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
// A small collection keeps the menu readable and storage bounded; the oldest
// state is dropped when a new one would exceed the count.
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
export function stateCompatibility(record, identity) {
  if (!record || typeof record !== "object" || !identity) {
    return { ok: false, reason: "payload" };
  }
  if (record.namespace !== identity.namespace
      || record.contentSha256 !== identity.contentSha256
      || record.system !== identity.system) {
    return { ok: false, reason: "game" };
  }
  if (record.buildId !== identity.buildId) {
    return { ok: false, reason: "build" };
  }
  if (record.profileId !== identity.profileId
      || record.configurationId !== identity.configurationId) {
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
  async function recentPreviews(items) {
    const records = (await readRecords()).sort(newestFirst);
    return items.map(item => {
      if (!item.contentSha256) return null;
      const record = records.find(entry => entry?.namespace === namespace &&
        entry.contentSha256 === item.contentSha256 && entry.system === item.system);
      return record ? { preview: record.preview } : null;
    });
  }

  async function removeKey(objectStore, key) {
    await requestValue(objectStore.delete(key));
  }

  // One write and its prune share a transaction, so a concurrent reader never
  // sees a game over its count.
  async function write(record) {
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
        await requestValue(objectStore.put(record));
        const records = await requestValue(objectStore.getAll());
        const same = (Array.isArray(records) ? records : [])
          .filter(entry => sameGame(entry, identity))
          .sort(newestFirst);
        // The quit state is the one the player did not have to remember, so it
        // never ages out; only manual states keep the five-slot cap.
        const pruneable = same.filter(entry => entry.slot !== "auto");
        for (const extra of pruneable.slice(STATE_MAX_COUNT)) {
          await removeKey(objectStore, stateKey(extra, extra.slot));
        }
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
