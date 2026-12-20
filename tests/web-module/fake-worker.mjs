// SPDX-License-Identifier: Apache-2.0
// A deterministic Worker stand-in backed by the real worker factory. Messages in
// each direction are structured-cloned with their transfer list into a queue and
// delivered by a microtask or an explicit drain(), so a test drives the real
// postMessage boundary without a browser.
import { createWorkerCore } from "../../examples/browser-player/core-worker.mjs";

export function createFakeWorker({ loadModule = url => import(url) } = {}) {
  const worker = {
    onmessage: null,
    onerror: null,
    onmessageerror: null,
    terminated: false,
    inbound: [], // main thread -> worker core, not yet delivered
    outbound: [], // worker core -> main thread, not yet delivered
    sent: [], // a copy of each outbound message, for assertions after transfer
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
      worker.outbound.push(structuredClone(message, { transfer: transfer ?? [] }));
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
    worker.inbound.push(structuredClone(message, { transfer }));
    queueMicrotask(() => { void drain(); });
  };
  worker.drain = drain;
  worker.terminate = () => {
    worker.terminated = true;
    worker.inbound.length = 0;
    worker.outbound.length = 0;
  };

  return worker;
}
