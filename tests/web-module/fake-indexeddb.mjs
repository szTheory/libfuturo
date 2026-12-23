// SPDX-License-Identifier: Apache-2.0
// A small in-memory IndexedDB for the save tests. It supports several
// databases and object stores, compound and single key paths, transaction
// complete/abort, versionchange closes and the fault controls the save store
// needs to prove its refusals.
//
// Adapted from tests/browser/battery-save-contract.test.mjs's makeIndexedDb,
// extended to multiple stores, databases() and Array key paths.

function clone(value) {
  return structuredClone(value);
}

function keyOf(keyPath, row) {
  if (Array.isArray(keyPath)) {
    return JSON.stringify(keyPath.map(field => row?.[field]));
  }
  return JSON.stringify(row?.[keyPath]);
}

function keyId(key) {
  return JSON.stringify(key);
}

export function makeIndexedDb({ seed = [] } = {}) {
  const databases = new Map(); // name -> Map(storeName -> { keyPath, rows })
  for (const database of seed) {
    const stores = new Map();
    for (const store of database.stores ?? []) {
      const rows = new Map();
      for (const row of store.rows ?? []) rows.set(keyOf(store.keyPath, row), clone(row));
      stores.set(store.name, { keyPath: store.keyPath, rows });
    }
    databases.set(database.name, stores);
  }

  const controls = {
    failNextOpen: false,
    forbidOpen: false,
    blockNextOpen: false,
    failNextPut: null,
    corruptNextReadback: false,
    corruptNextReadbackField: "payloadDigest",
    corruptOnNextRead: false,
    holdNextWriteComplete: false,
    cloneReads: false,
    databasesUnavailable: false,
    releaseWriteComplete: null,
  };
  const transactionEvents = [];
  const openCalls = [];
  let nextTransactionId = 1;

  function makeTransaction(databaseName, storeName, mode) {
    const state = databases.get(databaseName);
    const store = state?.get(storeName);
    if (!store) throw new Error(`missing object store: ${storeName}`);
    const tx = {
      mode, error: null, pending: 0, settled: false, heldCompletion: false,
      id: nextTransactionId++, staged: [], abortOnFinish: false,
    };
    transactionEvents.push({ type: "begin", id: tx.id, mode });

    const finish = () => {
      if (tx.heldCompletion || tx.settled || tx.pending > 0) return;
      if (tx.abortOnFinish) {
        tx.settled = true;
        transactionEvents.push({ type: "abort", id: tx.id });
        queueMicrotask(() => tx.onabort?.({ target: tx }));
        return;
      }
      if (mode === "readwrite" && controls.holdNextWriteComplete) {
        controls.holdNextWriteComplete = false;
        tx.heldCompletion = true;
        transactionEvents.push({ type: "hold", id: tx.id });
        controls.releaseWriteComplete = () => {
          controls.releaseWriteComplete = null;
          tx.heldCompletion = false;
          finish();
        };
        return;
      }
      tx.settled = true;
      if (mode === "readwrite") {
        for (const write of tx.staged) {
          if (write.kind === "put") store.rows.set(write.key, write.value);
          else store.rows.delete(write.key);
        }
        if (controls.corruptNextReadback) {
          controls.corruptNextReadback = false;
          controls.corruptOnNextRead = true;
        }
      }
      transactionEvents.push({ type: "complete", id: tx.id });
      queueMicrotask(() => tx.oncomplete?.({ target: tx }));
    };

    tx.objectStore = () => ({
      get(key) {
        transactionEvents.push({ type: "get", id: tx.id, key });
        const request = {};
        tx.pending += 1;
        queueMicrotask(() => {
          const staged = [...tx.staged].reverse().find(write => write.key === keyId(key));
          const stored = staged
            ? (staged.kind === "put" ? staged.value : undefined)
            : store.rows.get(keyId(key));
          let result = controls.cloneReads && stored !== undefined ? clone(stored) : stored;
          if (controls.corruptOnNextRead && result) {
            controls.corruptOnNextRead = false;
            result = clone(result);
            result[controls.corruptNextReadbackField] = "corrupt-readback";
          }
          request.result = result;
          request.onsuccess?.({ target: request });
          tx.pending -= 1;
          setImmediate(finish);
        });
        return request;
      },
      getAll() {
        transactionEvents.push({ type: "getAll", id: tx.id });
        const request = {};
        tx.pending += 1;
        queueMicrotask(() => {
          const rows = new Map(store.rows);
          for (const write of tx.staged) {
            if (write.kind === "put") rows.set(write.key, write.value);
            else rows.delete(write.key);
          }
          const values = [...rows.values()];
          request.result = controls.cloneReads ? values.map(clone) : values;
          request.onsuccess?.({ target: request });
          tx.pending -= 1;
          setImmediate(finish);
        });
        return request;
      },
      put(row) {
        transactionEvents.push({ type: "put", id: tx.id, key: keyOf(store.keyPath, row) });
        const request = {};
        const failure = controls.failNextPut;
        controls.failNextPut = null;
        tx.pending += 1;
        queueMicrotask(() => {
          if (failure === "quota" || failure === "write") {
            const error = new Error(`injected ${failure} fault`);
            error.name = failure === "quota" ? "QuotaExceededError" : "UnknownError";
            error.code = failure;
            request.error = error;
            tx.error = error;
            tx.abortOnFinish = true;
            request.onerror?.({ target: request });
            tx.pending -= 1;
            setImmediate(finish);
            return;
          }
          const key = keyOf(store.keyPath, row);
          tx.staged.push({ kind: "put", key, value: clone(row) });
          request.result = Array.isArray(store.keyPath)
            ? JSON.parse(key)
            : row[store.keyPath];
          request.onsuccess?.({ target: request });
          tx.pending -= 1;
          if (failure === "abort") tx.abortOnFinish = true;
          setImmediate(finish);
        });
        return request;
      },
      delete(key) {
        transactionEvents.push({ type: "delete", id: tx.id, key });
        const request = {};
        tx.pending += 1;
        queueMicrotask(() => {
          tx.staged.push({ kind: "delete", key: keyId(key) });
          request.onsuccess?.({ target: request });
          tx.pending -= 1;
          setImmediate(finish);
        });
        return request;
      },
    });
    tx.abort = () => {
      tx.abortOnFinish = true;
      setImmediate(finish);
    };
    setImmediate(finish);
    return tx;
  }

  function makeHandle(name, version) {
    const handle = {
      name,
      version: version ?? 1,
      closed: false,
      onversionchange: null,
      objectStoreNames: {
        contains: storeName => databases.get(name)?.has(storeName) ?? false,
      },
      createObjectStore(storeName, options = {}) {
        const stores = databases.get(name);
        const keyPath = options.keyPath ?? "id";
        stores.set(storeName, { keyPath, rows: new Map() });
        return { name: storeName, keyPath };
      },
      transaction(storeName, mode = "readonly") {
        if (handle.closed) throw new Error("connection is closed");
        return makeTransaction(name, storeName, mode);
      },
      close() { handle.closed = true; },
    };
    return handle;
  }

  const indexedDB = {
    get openCalls() { return openCalls; },
    get transactionEvents() { return transactionEvents; },
    get failNextOpen() { return controls.failNextOpen; },
    set failNextOpen(value) { controls.failNextOpen = value; },
    get forbidOpen() { return controls.forbidOpen; },
    set forbidOpen(value) { controls.forbidOpen = value; },
    get blockNextOpen() { return controls.blockNextOpen; },
    set blockNextOpen(value) { controls.blockNextOpen = value; },
    get failNextPut() { return controls.failNextPut; },
    set failNextPut(value) { controls.failNextPut = value; },
    get corruptNextReadback() { return controls.corruptNextReadback; },
    set corruptNextReadback(value) { controls.corruptNextReadback = value; },
    get corruptNextReadbackField() { return controls.corruptNextReadbackField; },
    set corruptNextReadbackField(value) { controls.corruptNextReadbackField = value; },
    get holdNextWriteComplete() { return controls.holdNextWriteComplete; },
    set holdNextWriteComplete(value) { controls.holdNextWriteComplete = value; },
    get cloneReads() { return controls.cloneReads; },
    set cloneReads(value) { controls.cloneReads = value; },
    get databasesUnavailable() { return controls.databasesUnavailable; },
    set databasesUnavailable(value) { controls.databasesUnavailable = value; },
    releaseWriteComplete() { controls.releaseWriteComplete?.(); },
    databaseNames() { return [...databases.keys()]; },
    rows(databaseName, storeName) { return databases.get(databaseName)?.get(storeName)?.rows; },
    seedRow(databaseName, storeName, row) {
      const store = databases.get(databaseName)?.get(storeName);
      if (!store) throw new Error(`missing object store: ${storeName}`);
      store.rows.set(keyOf(store.keyPath, row), clone(row));
    },
    databases() {
      if (controls.databasesUnavailable) return Promise.reject(new Error("not supported"));
      return Promise.resolve([...databases.keys()].map(name => ({ name, version: 1 })));
    },
    open(name, version) {
      openCalls.push({ name, version });
      if (controls.forbidOpen) throw new Error("forbidden IndexedDB.open entry");
      const request = {};
      queueMicrotask(() => {
        if (controls.failNextOpen) {
          controls.failNextOpen = false;
          request.error = new Error("injected open failure");
          request.onerror?.({ target: request });
          return;
        }
        if (controls.blockNextOpen) {
          controls.blockNextOpen = false;
          request.onblocked?.({ target: request });
          return;
        }
        if (!databases.has(name)) {
          const stores = new Map();
          databases.set(name, stores);
          const handle = makeHandle(name, version ?? 1);
          request.result = handle;
          let aborted = false;
          request.transaction = { abort() { aborted = true; } };
          request.onupgradeneeded?.({ target: request });
          if (aborted) {
            databases.delete(name);
            request.error = new Error("upgrade aborted");
            request.onerror?.({ target: request });
            return;
          }
          request.onsuccess?.({ target: request });
          return;
        }
        request.result = makeHandle(name, version);
        request.onsuccess?.({ target: request });
      });
      return request;
    },
  };
  return indexedDB;
}
