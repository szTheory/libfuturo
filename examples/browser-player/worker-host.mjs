// SPDX-License-Identifier: Apache-2.0
// The main-thread worker adapter: creates the module Worker from the manifest
// name, correlates request/response commands by integer id, drops stale epochs
// and returns frame buffers. `input` is fire-and-forget (no one-tick gate), and
// `attachAudio` transfers the node port and resolves on the audioAttached reply.
// Imports nothing: the protocol is injected and every URL arrives in the init
// payload, because the release folder digest-renames every sibling.
export function createWorkerHost({ workerUrl, protocol, onEvent, init, createWorker }) {
  // The only `new Worker` call site in the repository (D-02, D-24). A test
  // injects a deterministic stand-in through `createWorker`.
  const spawn = createWorker ?? (url => new Worker(url, { type: "module" }));

  const pending = new Map();
  // The slot and pool generation each forwarded frame buffer was sent with. The
  // worker cannot match a returned buffer by identity across a transfer, so the
  // adapter echoes this token with the release (WR-01).
  const releaseTokens = new WeakMap();
  let nextId = 1;
  // The epoch the adapter considers live; a successful load reply advances it.
  let liveEpoch = 0;
  let failed = false;
  let closed = false;
  let terminated = false;
  let readySettled = false;
  let readyOk = false;
  let closedWaiter = null;
  let eventSeq = 0;

  let resolveReady;
  let rejectReady;
  const ready = new Promise((resolve, reject) => {
    resolveReady = resolve;
    rejectReady = reject;
  });
  // A caller that never awaits `ready` must not trip an unhandled rejection.
  ready.catch(() => {});

  const worker = spawn(workerUrl);
  worker.onmessage = ({ data }) => receive(data);
  worker.onerror = () => fail();
  worker.onmessageerror = () => fail();
  // Post the init payload as soon as the worker exists.
  post(init, []);

  function post(message, transfer) {
    if (failed || closed) return;
    try {
      worker.postMessage(message, transfer ?? []);
    } catch {
      fail();
    }
  }

  function forward(event) {
    try {
      onEvent(event);
    } catch {
      // A host sink must not break the pump.
    }
  }

  function settlePending(value) {
    for (const entry of pending.values()) entry.reject(value);
    pending.clear();
  }

  // terminate() is idempotent: the worker is torn down once, whatever path asks.
  function terminateWorker() {
    if (terminated) return;
    terminated = true;
    try {
      worker.terminate();
    } catch {
      // Already gone.
    }
  }

  // Fail closed (D-19): reject everything, emit one stopped event, terminate and
  // never post again.
  function fail() {
    if (failed) return;
    failed = true;
    settlePending({ ok: false, code: "stopped" });
    if (!readySettled) {
      readySettled = true;
      rejectReady({ ok: false, code: "protocol" });
    }
    if (closedWaiter) {
      closedWaiter.reject({ ok: false, code: "stopped" });
      closedWaiter = null;
    }
    forward({ type: "stopped", epoch: liveEpoch, seq: (eventSeq += 1), reason: "stopped" });
    terminateWorker();
  }

  function onReady(message) {
    if (readySettled) return;
    readySettled = true;
    if (message.ok === true) {
      readyOk = true;
      resolveReady();
      return;
    }
    const code = typeof message.code === "string" ? message.code : "protocol";
    rejectReady({ ok: false, code });
    settlePending({ ok: false, code });
    failed = true;
    terminateWorker();
  }

  function onClosed() {
    if (!closedWaiter) return;
    const waiter = closedWaiter;
    closedWaiter = null;
    waiter.resolve({ ok: true });
  }

  // A successful reply must carry the payload its command promised, or the
  // caller would trust a shape it cannot use (D-09, WR-05).
  function isValidSuccess(type, message) {
    switch (type) {
      case "load":
        return Boolean(message.geometry)
          && Number.isInteger(message.geometry.width)
          && Number.isInteger(message.geometry.height)
          && Number.isInteger(message.geometry.parNum)
          && Number.isInteger(message.geometry.parDen)
          && Boolean(message.fps)
          && Number.isInteger(message.fps.num)
          && Number.isInteger(message.fps.den);
      case "copyMedia":
        return Number.isInteger(message.status)
          && (message.status !== 0
            || (message.bytes instanceof Uint8Array
              && Number.isInteger(message.extent)
              && (typeof message.identity === "string" || message.identity === null)
              && Number.isInteger(message.generation)));
      case "importMedia":
        return Number.isInteger(message.status) && Number.isInteger(message.generation);
      case "snapshot-capture":
        return message.bytes instanceof Uint8Array
          && Number.isInteger(message.extent)
          && message.extent === message.bytes.length;
      case "snapshot-restore":
        return Number.isInteger(message.status);
      default:
        return false;
    }
  }

  function onReply(message) {
    const entry = pending.get(message.id);
    if (!entry) return; // an unknown id is dropped
    pending.delete(message.id);
    // attachAudio is the one reply with no epoch requirement: the worker answers
    // it by id with the audioAttached shape (Q2). A failure rejects.
    if (entry.type === "attachAudio") {
      if (!protocol.isValidAudioAttached(message)) {
        entry.reject({ ok: false, code: "protocol" });
        return;
      }
      if (message.ok === true) entry.resolve(message);
      else entry.reject({ ok: false, code: "failed" });
      return;
    }
    // A malformed reply settles its request as a protocol error rather than
    // resolving the caller with a shape it cannot trust.
    if (typeof message.ok !== "boolean") {
      entry.reject({ ok: false, code: "protocol" });
      return;
    }
    if (message.ok !== true) {
      // A failed reply is resolved by id alone: the caller branches on the code.
      entry.resolve(message);
      return;
    }
    if (!Number.isInteger(message.epoch)) {
      entry.reject({ ok: false, code: "protocol" });
      return;
    }
    if (entry.type === "load") {
      // The load reply is the one reply that establishes the epoch; it must move
      // it forward, or it belongs to a superseded load (D-06).
      if (message.epoch <= liveEpoch) {
        entry.reject({ ok: false, code: "stopped" });
        return;
      }
      if (!isValidSuccess(entry.type, message)) {
        entry.reject({ ok: false, code: "protocol" });
        return;
      }
      liveEpoch = message.epoch;
      entry.resolve(message);
      return;
    }
    // A media reply must carry the live epoch; a stale one rejects, never hangs.
    if (message.epoch !== liveEpoch) {
      entry.reject({ ok: false, code: "stopped" });
      return;
    }
    if (!isValidSuccess(entry.type, message)) {
      entry.reject({ ok: false, code: "protocol" });
      return;
    }
    entry.resolve(message);
  }

  function onEventMessage(message) {
    if (!protocol.isValidEvent(message)) return; // N4: a malformed event is dropped
    if (message.type === "frame" && message.epoch !== liveEpoch) {
      // Return a dropped frame's buffer exactly once, then drop the frame (P6).
      // Its own token names the slot and pool it came from, so a stale buffer
      // can never be adopted into a live slot (WR-01).
      post({
        type: "release",
        buffer: message.pixels.buffer,
        slot: message.slot,
        pool: message.pool,
      }, [message.pixels.buffer]);
      return;
    }
    if (message.epoch !== liveEpoch) return; // a stale unsolicited event
    if (message.type === "frame") {
      // Record the token before forwarding: the sink releases the buffer
      // synchronously from inside onEvent.
      releaseTokens.set(message.pixels.buffer, { slot: message.slot, pool: message.pool });
    }
    forward(message);
  }

  function receive(message) {
    if (!message || typeof message !== "object") return;
    if (message.type === "ready") return onReady(message);
    if (message.type === "closed") return onClosed();
    if (message.id !== undefined) return onReply(message);
    return onEventMessage(message);
  }

  function request(type, fields) {
    if (failed || closed) return Promise.reject({ ok: false, code: "stopped" });
    const id = nextId;
    nextId += 1;
    return new Promise((resolve, reject) => {
      pending.set(id, { resolve, reject, type });
      post({ ...fields, id }, []);
    });
  }

  // The player passes its descriptor; the worker looks the descriptor up by name
  // in the init payload's systems table.
  function load(bytes, { system, region, attached } = {}) {
    const name = typeof system === "string" ? system : system?.name;
    const maxBytes = system && Number.isInteger(system.maxBytes)
      ? system.maxBytes
      : protocol.MAX_BYTES?.[name];
    // A new load supersedes every in-flight load. A copy or import the previous
    // session still owes is left to finish: cancelling it would silently drop
    // the final exact copy on a game switch (CR-01).
    for (const [id, entry] of pending) {
      if (entry.type !== "load") continue;
      entry.reject({ ok: false, code: "stopped" });
      pending.delete(id);
    }
    return request("load", {
      type: "load",
      epoch: liveEpoch,
      // Post the cartridge without transferring it: the player retains its copy
      // for a NES reset or a region/SaveKey reload.
      bytes,
      maxBytes,
      system: name,
      region,
      attached,
    });
  }

  // Fire-and-forget: no acknowledgement and no gate. The worker coalesces the
  // latest mask, so a refresh is never queued behind an outstanding one (D-16).
  function input(fields = {}) {
    if (failed || closed || !readyOk) return;
    post({ type: "input", epoch: liveEpoch, ...fields }, []);
  }

  // Fire-and-forget: the worker forwards it to the worklet on the audio port.
  function flush() {
    if (failed || closed || !readyOk) return;
    post({ type: "flush", epoch: liveEpoch }, []);
  }

  // Fire-and-forget: the main thread owns node.onprocessorerror and relays it
  // (Q1). The worker marks audio failed and keeps the core advancing silently.
  function audioFailed(reason) {
    if (failed || closed || !readyOk) return;
    post({ type: "audioFailed", epoch: liveEpoch, reason }, []);
  }

  // Request/response: transfer the node port and resolve on the audioAttached
  // reply. Both input and attachAudio cross the same channel, so the worker's
  // serial handling orders them (Q2).
  function attachAudio(port) {
    if (failed || closed) return Promise.reject({ ok: false, code: "stopped" });
    const id = nextId;
    nextId += 1;
    return new Promise((resolve, reject) => {
      pending.set(id, { resolve, reject, type: "attachAudio" });
      post({ type: "attachAudio", id, epoch: liveEpoch, port }, [port]);
    });
  }

  function copyMedia(options = {}) {
    return request("copyMedia", {
      type: "copyMedia",
      epoch: liveEpoch,
      mode: options.mode === "exact" ? "exact" : "mirror",
    });
  }

  function importMedia(bytes, rtcSeconds) {
    // Post the payload without transferring it: the player still owns the array.
    return request("importMedia", {
      type: "importMedia",
      ...(rtcSeconds ? { rtcSeconds } : {}),
      epoch: liveEpoch,
      bytes,
      advances: 0,
    });
  }

  // Request/response: the worker transfers the bridge's own snapshot copy.
  function captureSnapshot() {
    return request("snapshot-capture", {
      type: "snapshot-capture",
      epoch: liveEpoch,
    });
  }

  // Request/response: the player still owns the bytes, so no transfer list.
  function restoreSnapshot(bytes) {
    return request("snapshot-restore", {
      type: "snapshot-restore",
      epoch: liveEpoch,
      bytes,
    });
  }

  function stop() {
    post({ type: "stop", epoch: liveEpoch }, []);
  }

  function release(buffer) {
    const token = releaseTokens.get(buffer);
    // A buffer the adapter never sent, or one already transferred (byteLength 0
    // once detached), has nothing to return. Posting it would throw
    // DataCloneError and fail the whole worker (WR-01).
    if (!token || buffer.byteLength === 0) return;
    releaseTokens.delete(buffer);
    post({ type: "release", buffer, ...token }, [buffer]);
  }

  function shutdown() {
    if (failed || closed) return Promise.reject({ ok: false, code: "stopped" });
    return new Promise((resolve, reject) => {
      closedWaiter = { resolve, reject };
      post({ type: "shutdown" }, []);
    });
  }

  function terminate() {
    failed = true;
    // A caller awaiting the first `ready` must not hang once the worker is gone.
    if (!readySettled) {
      readySettled = true;
      rejectReady({ ok: false, code: "stopped" });
    }
    settlePending({ ok: false, code: "stopped" });
    if (closedWaiter) {
      closedWaiter.reject({ ok: false, code: "stopped" });
      closedWaiter = null;
    }
    terminateWorker();
  }

  function close() {
    closed = true;
    settlePending({ ok: false, code: "stopped" });
    if (closedWaiter) {
      closedWaiter.reject({ ok: false, code: "stopped" });
      closedWaiter = null;
    }
  }

  return {
    ready, load, input, flush, audioFailed, attachAudio,
    copyMedia, importMedia, captureSnapshot, restoreSnapshot,
    stop, release, shutdown, terminate, close,
  };
}
