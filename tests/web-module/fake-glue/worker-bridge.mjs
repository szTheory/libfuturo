// SPDX-License-Identifier: Apache-2.0
// The real adapter with a fake worker injected, so the tracer exercises the
// shipped adapter and the shipped worker factory together. It forwards the init
// payload, supplies a fake worker from fake-worker.mjs and registers that
// worker's drain.
import { createWorkerHost as createAdapter } from "../../../examples/browser-player/worker-host.mjs";
import { createFakeWorker } from "../fake-worker.mjs";
import { registerDrain } from "./drain.mjs";

// The most recently created fake worker and adapter, so a test can inspect what
// crossed the boundary. The player loads this module by URL, so the binding is
// live.
export let lastWorker = null;
export let lastAdapter = null;

export function createWorkerHost({ protocol, onEvent, init }) {
  const worker = createFakeWorker();
  lastWorker = worker;
  registerDrain(() => { void worker.drain(); });
  const adapter = createAdapter({
    workerUrl: "core-worker.mjs",
    protocol,
    onEvent,
    init,
    createWorker: () => worker,
  });
  lastAdapter = adapter;
  return adapter;
}
