// SPDX-License-Identifier: Apache-2.0
// Browser-side recents. A small IndexedDB store under the app origin holding a
// display name, the system and when the game was opened. It never holds a path,
// a file handle or the game's bytes. The desktop shell owns its own recents
// (electron/recents.cjs) and sends names and ids only; this store is the
// browser's fallback because a page cannot reopen a file it no longer has.
const DATABASE = "libfuturo-recents";
const DATABASE_VERSION = 1;
const STORE = "recents";
const NAME_MAX = 80;
export const MAX_RECENTS = 5;

// A display name is the basename without its extension, with control characters
// removed and capped. It is never a path.
export function displayName(fileName) {
  const base = String(fileName ?? "").split(/[\\/]/).pop() ?? "";
  const stem = base.replace(/\.[^.]+$/, "").replace(/[\u0000-\u001f\u007f]/g, "").trim();
  return stem.slice(0, NAME_MAX) || "Untitled game";
}

function requestValue(request) {
  return new Promise((resolve, reject) => {
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error ?? new Error("recents request failed"));
  });
}

function transactionDone(transaction) {
  return new Promise((resolve, reject) => {
    transaction.oncomplete = () => resolve();
    transaction.onerror = () => reject(transaction.error ?? new Error("recents transaction failed"));
    transaction.onabort = () => reject(transaction.error ?? new Error("recents transaction aborted"));
  });
}

function openDatabase(indexedDB) {
  if (!indexedDB || typeof indexedDB.open !== "function") {
    return Promise.reject(new Error("IndexedDB is unavailable"));
  }
  return new Promise((resolve, reject) => {
    let request;
    try {
      request = indexedDB.open(DATABASE, DATABASE_VERSION);
    } catch (error) {
      reject(error);
      return;
    }
    request.onupgradeneeded = () => {
      const database = request.result;
      if (!database.objectStoreNames.contains(STORE)) {
        database.createObjectStore(STORE, { keyPath: "key" });
      }
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error ?? new Error("recents could not open"));
    request.onblocked = () => reject(new Error("recents open was blocked"));
  });
}

/**
 * The browser store. Every operation opens a short-lived connection, so a
 * blocked version change is visible instead of hanging. A missing or broken
 * IndexedDB degrades to an empty list; recents are a convenience, not a save.
 */
export function createRecents({ indexedDB = globalThis.indexedDB } = {}) {
  let databasePromise = null;
  const database = () => {
    if (!databasePromise) databasePromise = openDatabase(indexedDB);
    return databasePromise;
  };

  async function list() {
    try {
      const db = await database();
      const transaction = db.transaction(STORE, "readonly");
      const done = transactionDone(transaction);
      const records = await requestValue(transaction.objectStore(STORE).getAll());
      await done;
      return records
        .filter(record => record && typeof record.name === "string"
          && typeof record.system === "string")
        .sort((left, right) => (right.openedAt ?? 0) - (left.openedAt ?? 0))
        .slice(0, MAX_RECENTS)
        .map(record => ({ name: record.name, system: record.system }));
    } catch {
      return [];
    }
  }

  async function record({ fileName, name, system, openedAt = Date.now() } = {}) {
    const label = typeof name === "string" && name ? name : displayName(fileName);
    const machine = system === "nes" ? "nes" : "a78";
    try {
      const db = await database();
      const transaction = db.transaction(STORE, "readwrite");
      const done = transactionDone(transaction);
      await requestValue(transaction.objectStore(STORE).put({
        key: `${machine}:${label}`, name: label, system: machine, openedAt,
      }));
      await done;
      // Keep only the newest MAX_RECENTS rows.
      const all = await list();
      if (all.length >= MAX_RECENTS) {
        const keep = new Set(all.map(entry => `${entry.system}:${entry.name}`));
        const cleanup = db.transaction(STORE, "readwrite");
        const cleanupDone = transactionDone(cleanup);
        const store = cleanup.objectStore(STORE);
        const keys = await requestValue(store.getAllKeys());
        for (const key of keys) {
          if (!keep.has(key)) store.delete(key);
        }
        await cleanupDone;
      }
      return { name: label, system: machine };
    } catch {
      return null;
    }
  }

  async function clear() {
    try {
      const db = await database();
      const transaction = db.transaction(STORE, "readwrite");
      const done = transactionDone(transaction);
      transaction.objectStore(STORE).clear();
      await done;
    } catch {
      // The store is best effort.
    }
  }

  return { list, record, clear };
}
