// SPDX-License-Identifier: Apache-2.0
// A deterministic Worker stand-in backed by the real worker factory. Messages in
// each direction are structured-cloned with their transfer list into a queue and
// delivered by a microtask or an explicit drain(), so a test drives the real
// postMessage boundary without a browser. `defer` and `withhold` let a test hold
// a chosen reply and `postedTypes` records what the main thread sent.
import { createWorkerCore } from "../../examples/browser-player/core-worker.mjs";

export function createFakeWorker({
  loadModule = url => import(url),
  defer = null, // (message) => boolean: hold the reply until deliverHeld()
  withhold = null, // (message) => boolean: record the reply but never deliver it
} = {}) {
  const worker = {
    onmessage: null,
    onerror: null,
    onmessageerror: null,
    terminated: false,
    inbound: [], // main thread -> worker core, not yet delivered
    outbound: [], // worker core -> main thread, not yet delivered
    sent: [], // a copy of each outbound message, for assertions after transfer
    held: [], // outbound replies a test deferred
    postedTypes: [], // ordered message types the main thread posted
    terminations: 0,
  };

  // Copy what a test needs before the transfer detaches the buffer.
  function snapshot(message) {
    return {
      type: message.type,
      epoch: message.epoch,
      seq: message.seq,
      advances: message.advances,
      frames: message.frames,
      skipped: message.skipped,
      width: message.width,
      height: message.height,
      pixels: message.pixels instanceof Uint8Array ? Uint8Array.from(message.pixels) : null,
    };
  }

  const core = createWorkerCore({
    // The worker's own post: clone with the transfer list, exactly as a port
    // moves ownership, so a transferred buffer detaches on the sending side.
    post: (message, transfer) => {
      if (worker.terminated) return;
      worker.sent.push(snapshot(message));
      const cloned = structuredClone(message, { transfer: transfer ?? [] });
      if (withhold?.(message)) return;
      if (defer?.(message)) {
        worker.held.push(cloned);
        return;
      }
      worker.outbound.push(cloned);
    },
    loadModule,
  });
  worker.core = core;

  function flush() {
    while (worker.outbound.length) {
      const data = worker.outbound.shift();
      worker.onmessage?.({ data });
    }
  }

  let draining = null;
  function drain() {
    draining ??= (async () => {
      try {
        while (worker.inbound.length) {
          const next = worker.inbound.shift();
          await core.receive(next);
          flush();
        }
        flush();
      } finally {
        draining = null;
      }
    })();
    return draining;
  }

  worker.postMessage = (message, transfer = []) => {
    if (worker.terminated) return;
    worker.postedTypes.push(message.type);
    worker.inbound.push(structuredClone(message, { transfer }));
    queueMicrotask(() => { void drain(); });
  };
  worker.drain = drain;
  // Release every reply a test deferred, in the order it was produced.
  worker.deliverHeld = () => {
    worker.outbound.push(...worker.held.splice(0));
    flush();
  };
  worker.terminate = () => {
    worker.terminations += 1;
    worker.terminated = true;
    worker.inbound.length = 0;
    worker.outbound.length = 0;
  };

  return worker;
}

// A pure recording transport for adapter tests: no core, no factory. The test
// drives both directions by hand and can inspect exactly what the adapter
// posted, in order, and how often it terminated the worker.
export function createRecordingWorker() {
  const worker = {
    onmessage: null,
    onerror: null,
    onmessageerror: null,
    posted: [], // ordered message types the adapter posted
    messages: [], // a clone of each posted message
    terminations: 0,
    postMessage(message, transfer = []) {
      this.posted.push(message.type);
      this.messages.push(structuredClone(message, { transfer }));
    },
    terminate() {
      this.terminations += 1;
    },
    // Deliver a message to the adapter, as the worker's onmessage would.
    deliver(data) {
      this.onmessage?.({ data });
    },
    // Fire the worker's failure handlers.
    fail() {
      this.onerror?.({});
    },
    failMessage() {
      this.onmessageerror?.({});
    },
    last(type) {
      return this.messages.filter(message => message.type === type).at(-1);
    },
    count(type) {
      return this.posted.filter(name => name === type).length;
    },
  };
  return worker;
}
