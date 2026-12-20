// SPDX-License-Identifier: Apache-2.0
// The D-22 deterministic test adapter. It exports the same factory name the
// player imports and wraps the real in-process host with the injected protocol,
// the real pacer and a glue loader built from the init system table. Load and
// the media commands defer to a microtask so the round trip is observable; ticks
// run the host synchronously, queue their events plus a synthetic tickDone, and
// register a drain that fake-dom calls at the end of page.tick().
import { createInProcessHost } from "../../../examples/browser-player/in-process-host.mjs";
import { createPacer } from "../../../examples/browser-player/pacing.mjs";
import { registerDrain } from "./drain.mjs";

export function createWorkerHost({ protocol, onEvent, init }) {
  const systems = init?.systems ?? {};
  const queue = [];
  let epoch = 0;
  let seq = 0;
  let lastAdvances = 0;
  let skipped = 0;
  let closed = false;

  async function loadGlue(descriptor) {
    const asset = systems[descriptor.name]
      ?? (descriptor.name === "bin" ? systems.a78 : undefined);
    if (!asset) throw new Error("no core module for this system");
    const glue = await import(new URL(asset.module, init.assetBase).href);
    return glue.default({
      locateFile: file => new URL(
        file.endsWith(".wasm") && asset.wasm ? asset.wasm : file, init.assetBase).href,
    });
  }

  const inner = createInProcessHost({
    createPacer,
    protocol,
    loadGlue,
    onEvent: event => {
      if (event.type === "frame") lastAdvances = event.advances;
      queue.push(event);
    },
  });

  const unregister = registerDrain(() => {
    while (queue.length) onEvent(queue.shift());
  });

  // A microtask round trip: the copy is not synchronous, so the flush timing the
  // pre-refactor golden recorded changes.
  const later = run => Promise.resolve().then(run);

  async function load(bytes, options = {}) {
    const reply = await later(() => inner.load(bytes, options));
    if (reply.ok) epoch = reply.epoch;
    return reply;
  }

  function tick(args = {}) {
    if (closed) return;
    const before = lastAdvances;
    inner.tick(args);
    queue.push({
      type: "tickDone",
      epoch,
      seq: (seq += 1),
      advances: lastAdvances,
      frames: lastAdvances - before,
      skipped,
    });
    skipped = 0;
  }

  function copyMedia(options = {}) {
    return later(() => inner.copyMedia(options));
  }

  function importMedia(bytes) {
    return later(() => inner.importMedia(bytes));
  }

  function stop() {
    inner.stop();
  }

  // The borrowed fake-heap buffer is never transferred, so release is a no-op.
  function release() {}

  function shutdown() {
    inner.close();
    return Promise.resolve({ ok: true });
  }

  function terminate() {
    closed = true;
    inner.close();
  }

  function close() {
    closed = true;
    unregister();
    inner.close();
  }

  return {
    ready: Promise.resolve(),
    load, tick, copyMedia, importMedia, stop, release, shutdown, terminate, close,
  };
}
