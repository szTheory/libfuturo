// SPDX-License-Identifier: Apache-2.0
// Browser-side recents. A small IndexedDB store under the app origin holding a
// display name, system, content digest, last-opened time and pause thumbnails.
// It never holds a path,
// a file handle or the game's bytes. The desktop shell owns its own recents
// (electron/recents.cjs) and sends names and ids only; this store is the
// browser's fallback because a page cannot reopen a file it no longer has.
const DATABASE = "libfuturo-recents";
const DATABASE_VERSION = 2;
const STORE = "recents";
const PREVIEWS = "previews";
const NAME_MAX = 80;
export const MAX_RECENTS = 50;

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
      if (!database.objectStoreNames.contains(PREVIEWS)) {
        database.createObjectStore(PREVIEWS, { keyPath: "contentSha256" });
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
        .map(record => ({ name: record.name, system: record.system, contentSha256: record.contentSha256 }));
    } catch {
      return [];
    }
  }

  async function record({ fileName, name, system, contentSha256, openedAt = Date.now() } = {}) {
    const label = typeof name === "string" && name ? name : displayName(fileName);
    const machine = ["nes", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"].includes(system) ? system : "a78";
    try {
      const db = await database();
      const transaction = db.transaction(STORE, "readwrite");
      const done = transactionDone(transaction);
      await requestValue(transaction.objectStore(STORE).put({
        key: `${machine}:${label}`, name: label, system: machine, openedAt, contentSha256,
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

  // The desktop shell owns its history. Both hosts can keep a bounded
  // thumbnail cache here, keyed by game content rather than filename.
  async function savePreview(contentSha256, preview, { fallback = false } = {}) {
    if (!contentSha256 || !preview || preview.length > 512 * 1024) return;
    const db = await database();
    const transaction = db.transaction(PREVIEWS, "readwrite");
    const done = transactionDone(transaction);
    const store = transaction.objectStore(PREVIEWS);
    if (fallback && await requestValue(store.get(contentSha256))) return;
    store.put({ contentSha256, preview, capturedAt: Date.now(), fallback });
    const count = await requestValue(store.count());
    if (count > MAX_RECENTS) {
      const entries = await requestValue(store.getAll());
      entries.sort((a, b) => b.capturedAt - a.capturedAt);
      for (const entry of entries.slice(MAX_RECENTS)) store.delete(entry.contentSha256);
    }
    await done;
  }

  async function previews() {
    const db = await database();
    const transaction = db.transaction(PREVIEWS, "readonly");
    const done = transactionDone(transaction);
    const entries = await requestValue(transaction.objectStore(PREVIEWS).getAll());
    await done;
    return new Map(entries.map(entry => [entry.contentSha256, entry.fallback ? { fallback: entry.preview } : entry.preview]));
  }

  async function clear() {
    try {
      const db = await database();
      const transaction = db.transaction([STORE, PREVIEWS], "readwrite");
      const done = transactionDone(transaction);
      transaction.objectStore(STORE).clear();
      transaction.objectStore(PREVIEWS).clear();
      await done;
    } catch {
      // The store is best effort.
    }
  }

  // Captures have their own lifetime. Clearing recents or hover previews
  // must never remove a player's screenshots or recordings.
  async function captureStore(mode, operation) {
    const request = indexedDB.open("libfuturo-captures", 1);
    request.onupgradeneeded = () => {
      const db = request.result;
      db.createObjectStore("items", { autoIncrement: true });
      db.createObjectStore("media");
    };
    const db = await requestValue(request);
    try {
      const tx = db.transaction(["items", "media"], mode);
      const done = transactionDone(tx);
      const result = await operation(tx.objectStore("items"), tx.objectStore("media"));
      await done;
      return result;
    } finally {
      db.close();
    }
  }

  function saveCapture(item, blob) {
    return captureStore("readwrite", async (items, media) => {
      const key = await requestValue(items.add(item));
      await requestValue(media.add(blob, key));
    });
  }

  function captures() {
    return captureStore("readonly", async items => {
      const [keys, entries] = await Promise.all([
        requestValue(items.getAllKeys()), requestValue(items.getAll()),
      ]);
      return entries.map((entry, i) => ({ ...entry, key: keys[i] })).reverse();
    });
  }

  function captureMedia(key) {
    return captureStore("readonly", (_, media) => requestValue(media.get(key)));
  }

  function favoriteCapture(key, favorite) {
    return captureStore("readwrite", async items => {
      const item = await requestValue(items.get(key));
      if (!item) throw new Error("Missing capture");
      await requestValue(items.put({ ...item, favorite }, key));
    });
  }

  function deleteCapture(key) {
    return captureStore("readwrite", (items, media) => Promise.all([
      requestValue(items.delete(key)), requestValue(media.delete(key)),
    ]));
  }

  return { list, record, clear, savePreview, previews, encodePreview, saveCapture, captures, captureMedia,
    favoriteCapture, deleteCapture };
}

// A single silent VP8 track with one cluster. The sampled frames are already
// ordered at 100 ms intervals. Encode only after pause or for the startup clip.
export async function encodePreview(frames) {
  const blocks = [];
  let failed = false;
  const encoder = new VideoEncoder({
    error: () => { failed = true; },
    output(chunk) {
      const block = new Uint8Array(chunk.byteLength + 4);
      const ms = Math.round(chunk.timestamp / 1000);
      block.set([0x81, ms >> 8, ms & 255, chunk.type === "key" ? 0x80 : 0]);
      chunk.copyTo(block.subarray(4));
      blocks.push(block);
    },
  });
  try {
    encoder.configure({ codec: "vp8", width: 320, height: 240, framerate: 10, bitrate: 300000 });
    for (const [index, image] of frames.entries()) {
      const frame = new VideoFrame(image, { timestamp: index * 100000, duration: 100000 });
      try { encoder.encode(frame, { keyFrame: index === 0 }); }
      finally { frame.close(); }
    }
    await encoder.flush();
  } finally {
    if (encoder.state !== "closed") encoder.close();
  }
  if (failed || blocks.length !== frames.length) throw new Error("Incomplete preview");
  // EBML IDs are fixed here. A four-byte VINT accommodates every bounded
  // payload, including the video track and the entire segment.
  const element = (id, ...parts) => {
    const size = parts.reduce((sum, part) => sum + part.length, 0);
    const bytes = new Uint8Array(id.length + 4 + size);
    bytes.set(id);
    new DataView(bytes.buffer).setUint32(id.length, 0x10000000 + size);
    let offset = id.length + 4;
    for (const part of parts) {
      bytes.set(part, offset);
      offset += part.length;
    }
    return bytes;
  };
  const header = element([0x1a, 0x45, 0xdf, 0xa3],
    [0x42, 0x86, 0x81, 1, 0x42, 0xf7, 0x81, 1, 0x42, 0xf2, 0x81, 4, 0x42, 0xf3, 0x81, 8],
    [0x42, 0x82, 0x84, 119, 101, 98, 109, 0x42, 0x87, 0x81, 2, 0x42, 0x85, 0x81, 2]);
  const duration = new Uint8Array(8);
  new DataView(duration.buffer).setFloat64(0, frames.length * 100);
  const info = element([0x15, 0x49, 0xa9, 0x66],
    [0x2a, 0xd7, 0xb1, 0x83, 0x0f, 0x42, 0x40],
    element([0x44, 0x89], duration));
  const tracks = element([0x16, 0x54, 0xae, 0x6b], element([0xae],
    [0xd7, 0x81, 1, 0x73, 0xc5, 0x81, 1, 0x83, 0x81, 1, 0x86, 0x85, 86, 95, 86, 80, 56],
    [0x23, 0xe3, 0x83, 0x84, 0x05, 0xf5, 0xe1, 0x00],
    element([0xe0], [0xb0, 0x82, 1, 64, 0xba, 0x81, 240])));
  const cluster = element([0x1f, 0x43, 0xb6, 0x75], [0xe7, 0x81, 0],
    ...blocks.map(block => element([0xa3], block)));
  const segment = element([0x18, 0x53, 0x80, 0x67], info, tracks, cluster);
  const result = new Uint8Array(header.length + segment.length);
  result.set(header);
  result.set(segment, header.length);
  return result;
}
