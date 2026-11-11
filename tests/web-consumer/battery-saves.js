/* SPDX-License-Identifier: Apache-2.0 */
(() => {
  "use strict";

  const DATABASE = "libfuturo-battery-saves";
  const STORE = "saves";
  const ENVELOPE_VERSION = 1;
  const MEDIA_EXTENT = 34816;
  const MAX_ENVELOPE_BYTES = 48 * 1024;
  const IDENTITY_FIELDS = [
    "contentDigest",
    "coreId",
    "coreBuildId",
    "libfuturoBuildId",
    "apiRevision",
    "behaviorRevision",
    "profileId",
    "configurationId",
    "mediaIdentity",
    "mediaExtentBytes",
    "envelopeVersion",
  ];

  function equalIdentity(left, right) {
    return IDENTITY_FIELDS.every(field => left?.[field] === right?.[field]);
  }

  function equalObservedValue(left, right, leftPairs = new Map(), rightPairs = new Map()) {
    if (Object.is(left, right)) return true;
    if (left === null || right === null || typeof left !== "object" || typeof right !== "object") {
      return false;
    }
    const leftTag = Object.prototype.toString.call(left);
    if (leftTag !== Object.prototype.toString.call(right)) return false;
    if (leftPairs.has(left) || rightPairs.has(right)) {
      return leftPairs.get(left) === right && rightPairs.get(right) === left;
    }
    leftPairs.set(left, right);
    rightPairs.set(right, left);

    if (leftTag === "[object Date]") {
      return Object.is(Date.prototype.getTime.call(left), Date.prototype.getTime.call(right));
    }
    if (leftTag === "[object RegExp]") {
      return left.source === right.source && left.flags === right.flags;
    }
    if (leftTag === "[object ArrayBuffer]") {
      const leftBytes = new Uint8Array(left);
      const rightBytes = new Uint8Array(right);
      return leftBytes.length === rightBytes.length &&
        leftBytes.every((byte, index) => byte === rightBytes[index]);
    }
    if (ArrayBuffer.isView(left)) {
      if (!ArrayBuffer.isView(right) || left.constructor !== right.constructor ||
          left.byteLength !== right.byteLength) return false;
      const leftBytes = new Uint8Array(left.buffer, left.byteOffset, left.byteLength);
      const rightBytes = new Uint8Array(right.buffer, right.byteOffset, right.byteLength);
      return leftBytes.every((byte, index) => byte === rightBytes[index]);
    }
    if (leftTag === "[object Map]") {
      if (left.size !== right.size) return false;
      const leftEntries = Array.from(left.entries());
      const rightEntries = Array.from(right.entries());
      return leftEntries.every(([key, value], index) =>
        equalObservedValue(key, rightEntries[index][0], leftPairs, rightPairs) &&
        equalObservedValue(value, rightEntries[index][1], leftPairs, rightPairs));
    }
    if (leftTag === "[object Set]") {
      if (left.size !== right.size) return false;
      const leftValues = Array.from(left.values());
      const rightValues = Array.from(right.values());
      return leftValues.every((value, index) =>
        equalObservedValue(value, rightValues[index], leftPairs, rightPairs));
    }
    if (Array.isArray(left) !== Array.isArray(right) ||
        (Array.isArray(left) && left.length !== right.length) || leftTag !== "[object Object]" && !Array.isArray(left)) {
      return false;
    }
    const leftKeys = Object.keys(left).sort();
    const rightKeys = Object.keys(right).sort();
    return leftKeys.length === rightKeys.length &&
      leftKeys.every((key, index) => key === rightKeys[index] &&
        equalObservedValue(left[key], right[key], leftPairs, rightPairs));
  }

  function hasExactKeys(value, fields) {
    if (!value || typeof value !== "object" || Array.isArray(value)) return false;
    const keys = Object.keys(value);
    return keys.length === fields.length && fields.every(field => Object.hasOwn(value, field));
  }

  function boundedEnvelopeBytes(row, payloadLength) {
    const metadata = {
      contentDigest: row.contentDigest,
      identity: row.identity,
      envelopeVersion: row.envelopeVersion,
      hostRevision: row.hostRevision,
      payloadDigest: row.payloadDigest,
    };
    return new TextEncoder().encode(JSON.stringify(metadata)).byteLength + payloadLength;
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

  function openDatabase(indexedDB) {
    if (!indexedDB || typeof indexedDB.open !== "function") {
      return Promise.reject(Object.assign(new Error("IndexedDB is unavailable"), { code: "unavailable" }));
    }
    return new Promise((resolve, reject) => {
      let abandoned = false;
      let request;
      try {
        request = indexedDB.open(DATABASE, 1);
      } catch (error) {
        reject(error);
        return;
      }
      request.onupgradeneeded = () => {
        const database = request.result;
        if (!database.objectStoreNames.contains(STORE)) {
          database.createObjectStore(STORE, { keyPath: "contentDigest" });
        }
      };
      request.onsuccess = () => {
        if (abandoned) {
          request.result?.close?.();
          return;
        }
        resolve(request.result);
      };
      request.onerror = () => {
        abandoned = true;
        reject(Object.assign(
          new Error("IndexedDB could not be opened"),
          { code: "unavailable", cause: request.error },
        ));
      };
      request.onblocked = () => {
        abandoned = true;
        reject(Object.assign(new Error("IndexedDB open was blocked"), { code: "unavailable" }));
      };
    });
  }

  function toHex(bytes) {
    return Array.from(bytes, value => value.toString(16).padStart(2, "0")).join("");
  }

  async function sha256(bytes) {
    const digest = await window.crypto.subtle.digest("SHA-256", bytes);
    return toHex(new Uint8Array(digest));
  }

  function payloadBytes(value) {
    if (value instanceof Uint8Array) return value;
    if (value instanceof ArrayBuffer) return new Uint8Array(value);
    return null;
  }

  function exactRow(left, right) {
    if (!left || !right || left.hostRevision !== right.hostRevision ||
        left.payloadDigest !== right.payloadDigest ||
        left.envelopeVersion !== right.envelopeVersion ||
        !equalIdentity(left.identity, right.identity)) return false;
    const leftBytes = payloadBytes(left.payload);
    const rightBytes = payloadBytes(right.payload);
    return leftBytes !== null && rightBytes !== null &&
      leftBytes.length === rightBytes.length &&
      leftBytes.every((value, index) => value === rightBytes[index]);
  }

  function createStore(indexedDB = window.indexedDB) {
    async function read(contentDigest) {
      const database = await openDatabase(indexedDB);
      try {
        const transaction = database.transaction(STORE, "readonly");
        const done = transactionDone(transaction);
        try {
          const row = await requestValue(transaction.objectStore(STORE).get(contentDigest));
          await done;
          return row ?? null;
        } catch (error) {
          try { transaction.abort(); } catch {}
          await done.catch(() => {});
          throw error;
        }
      } finally {
        database.close();
      }
    }

    return {
      async lookup(identity) {
        return read(identity.contentDigest);
      },

      async validate(row, identity) {
        const rowFields = ["contentDigest", "identity", "envelopeVersion", "hostRevision", "payload", "payloadDigest"];
        if (!hasExactKeys(row, rowFields) || !hasExactKeys(row.identity, IDENTITY_FIELDS) ||
            row.contentDigest !== identity.contentDigest ||
            !/^sha256:[0-9a-f]{64}$/.test(row.contentDigest) ||
            row.envelopeVersion !== ENVELOPE_VERSION ||
            !equalIdentity(row.identity, identity) ||
            !Number.isSafeInteger(row.hostRevision) || row.hostRevision < 1) return false;
        const bytes = payloadBytes(row.payload);
        if (!bytes || bytes.length !== MEDIA_EXTENT ||
            boundedEnvelopeBytes(row, bytes.byteLength) > MAX_ENVELOPE_BYTES ||
            identity.mediaExtentBytes !== MEDIA_EXTENT ||
            typeof row.payloadDigest !== "string") return false;
        return (await sha256(bytes)) === row.payloadDigest;
      },

      async replace(identity, payload, expectedRevision) {
        const bytes = payloadBytes(payload);
        if (!bytes || bytes.length !== MEDIA_EXTENT ||
            bytes.byteLength > MAX_ENVELOPE_BYTES ||
            identity.mediaExtentBytes !== MEDIA_EXTENT ||
            !Number.isSafeInteger(expectedRevision) || expectedRevision < 0) {
          throw Object.assign(new Error("battery envelope exceeded its validated bounds"), { code: "refused" });
        }
        const ownedBytes = Uint8Array.from(bytes);
        const nextRevision = expectedRevision + 1;
        const row = {
          contentDigest: identity.contentDigest,
          identity: { ...identity },
          envelopeVersion: ENVELOPE_VERSION,
          hostRevision: nextRevision,
          payload: ownedBytes,
          payloadDigest: await sha256(ownedBytes),
        };
        const database = await openDatabase(indexedDB);
        try {
          const transaction = database.transaction(STORE, "readwrite");
          const done = transactionDone(transaction);
          const objectStore = transaction.objectStore(STORE);
          try {
            const current = await requestValue(objectStore.get(identity.contentDigest));
            const actualRevision = current?.hostRevision ?? 0;
            if (actualRevision !== expectedRevision) {
              try { transaction.abort(); } catch {}
              await done.catch(() => {});
              throw Object.assign(new Error("battery save revision changed in another session"), { code: "conflict" });
            }
            await requestValue(objectStore.put(row));
            await done;
          } catch (error) {
            try { transaction.abort(); } catch {}
            await done.catch(() => {});
            throw error;
          }
        } catch (error) {
          database.close();
          throw error;
        }
        database.close();

        let readback;
        try {
          readback = await read(identity.contentDigest);
        } catch (error) {
          throw Object.assign(new Error("battery save committed but exact readback failed"), {
            code: "uncertain",
            cause: error,
          });
        }
        if (!exactRow(row, readback)) {
          throw Object.assign(new Error("battery save committed but exact readback differed"), { code: "uncertain" });
        }
        return { status: "saved", revision: nextRevision };
      },

      async delete(identity, observedToken) {
        if (!identity || typeof identity.contentDigest !== "string" ||
            typeof observedToken !== "object" || observedToken === null ||
            !Object.prototype.hasOwnProperty.call(observedToken, "hasRevision") ||
            typeof observedToken.hasRevision !== "boolean" ||
            !Object.prototype.hasOwnProperty.call(observedToken, "revision")) {
          throw Object.assign(new Error("no observed save row is selected"), { code: "refused" });
        }
        const database = await openDatabase(indexedDB);
        try {
          const transaction = database.transaction(STORE, "readwrite");
          const done = transactionDone(transaction);
          try {
            const objectStore = transaction.objectStore(STORE);
            const current = await requestValue(objectStore.get(identity.contentDigest));
            const currentHasRevision = current !== null && current !== undefined &&
              Object.prototype.hasOwnProperty.call(Object(current), "hostRevision");
            const sameObservedRevision = currentHasRevision === observedToken.hasRevision &&
              (!currentHasRevision || equalObservedValue(current.hostRevision, observedToken.revision));
            if (!current || current.contentDigest !== identity.contentDigest || !sameObservedRevision) {
              try { transaction.abort(); } catch {}
              await done.catch(() => {});
              throw Object.assign(new Error("selected save row changed in another session"), { code: "conflict" });
            }
            await requestValue(objectStore.delete(identity.contentDigest));
            await done;
          } catch (error) {
            try { transaction.abort(); } catch {}
            await done.catch(() => {});
            throw error;
          }
        } finally {
          database.close();
        }
        return { status: "deleted" };
      },
    };
  }

  window.LibFuturoBatterySaves = {
    createStore,
    digestContent: async bytes => `sha256:${await sha256(bytes)}`,
    identityMatches: equalIdentity,
    envelopeVersion: ENVELOPE_VERSION,
    mediaExtentBytes: MEDIA_EXTENT,
  };
})();
