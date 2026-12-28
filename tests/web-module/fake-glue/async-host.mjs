// SPDX-License-Identifier: Apache-2.0
// The D-22 deterministic test adapter, v3. It exports the same factory name the
// player imports and wraps the real in-process host with the injected protocol,
// the real pacer and a glue loader built from the init system table. `input`
// runs the host synchronously on the fake page clock (so a multi-refresh
// page.tick advances that many frames), pushes audio chunks to the attached
// port, and queues the host events plus one `ring` report. Load and the media
// commands defer to a microtask so the round trip is observable.
import { createInProcessHost } from "../../../examples/browser-player/in-process-host.mjs";
import { createPacer } from "../../../examples/browser-player/pacing.mjs";
import { registerDrain } from "./drain.mjs";

const CHUNK = 192; // the worker's release quantum
const RESET_HOLD = 6; // the 7800 reset hold, spent per advance (D-17)

// Test-only observation of every input() the player makes, immediate or
// per-refresh. The counter never ships and the adapter never models the latch:
// the adapter advances on the fake page clock and the latch is the worker's
// (D-20, D-21).
export const counters = { inputs: 0 };

// Test-only ordered log of the adapter's input, stop and flush calls. The zero
// release, the stop and the flush cross one ordered channel, so the log proves
// the release is handled first and the flush follows the stop (A3, D-06, P6).
// It never ships.
export const calls = [];

export function createWorkerHost({ protocol, onEvent, init }) {
  const systems = init?.systems ?? {};
  const queue = [];
  let epoch = 0;
  let seq = 0;
  let audioSeq = 0;
  let lastAdvances = 0;
  let lastSystem = null;
  let audioPort = null;
  let totalSamples = 0;
  let resetHold = null; // { bits, frames }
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

  // The worker's sole audio send: the advance's samples leave as <=192-sample
  // chunks on the attached port, never on the main thread's event sink.
  function pushAudio(samples) {
    if (!audioPort || !(samples instanceof Int16Array) || samples.length === 0) return;
    for (let at = 0; at < samples.length; at += CHUNK) {
      const chunk = samples.slice(at, at + CHUNK);
      audioPort.postMessage({ seq: audioSeq, sentAt: 0, samples: chunk });
      audioSeq += 1;
      totalSamples += chunk.length;
    }
  }

  const inner = createInProcessHost({
    createPacer,
    protocol,
    loadGlue,
    onEvent: event => {
      if (event.type === "audio") {
        pushAudio(event.samples);
        return;
      }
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
    if (reply.ok) {
      epoch = reply.epoch;
      lastSystem = typeof options.system === "string"
        ? options.system : (options.system?.name ?? null);
    }
    return reply;
  }

  // The display's input, run synchronously at the page clock the display
  // advanced. The reset hold is armed once and spent by the advances this input
  // produces, so a six-frame hold covers six advances across two catch-ups.
  function input(fields = {}) {
    calls.push("input");
    if (closed) return;
    // Every post the player makes is counted, whether immediate or per-refresh
    // (D-20). The test asserts deltas, because earlier tests also post.
    counters.inputs += 1;
    if (fields.reset === true && lastSystem) {
      resetHold = { bits: systems[lastSystem]?.resetBits ?? 0, frames: RESET_HOLD };
    }
    const reset = resetHold && resetHold.frames > 0
      ? { bits: resetHold.bits, frames: resetHold.frames }
      : undefined;
    const before = lastAdvances;
    inner.tick({
      nowMs: globalThis.__pageNow(),
      buttons: fields.buttons ?? 0,
      audio: Boolean(fields.audio),
      reset,
    });
    const delta = lastAdvances - before;
    if (resetHold && delta > 0) {
      resetHold.frames = Math.max(0, resetHold.frames - delta);
      if (resetHold.frames === 0) resetHold = null;
    }
    queue.push({
      type: "ring",
      epoch,
      seq: (seq += 1),
      advances: lastAdvances,
      fill: 0,
      underruns: 0,
      drops: 0,
      received: totalSamples,
      currentFrame: 0,
      sampleRate: 48000,
      at: Math.round(globalThis.__pageNow()),
    });
  }

  // The port is transferred to the worker in production; the test adapter keeps
  // the reference and resolves, so the player's await succeeds.
  function attachAudio(port) {
    audioPort = port;
    return Promise.resolve({ ok: true });
  }

  function flush() {
    // Logged before the post so the ordered channel is observable across all
    // three messages: the release, the stop and the flush (D-06, P6).
    calls.push("flush");
    if (audioPort) audioPort.postMessage({ flush: true });
  }

  // The adapter has no worklet reports to fail; a relay is accepted and ignored.
  function audioFailed() {}

  function copyMedia(options = {}) {
    return later(() => inner.copyMedia(options));
  }

  function importMedia(bytes) {
    return later(() => inner.importMedia(bytes));
  }

  function captureSnapshot() {
    return later(() => inner.captureSnapshot());
  }

  function restoreSnapshot(bytes) {
    return later(() => inner.restoreSnapshot(bytes));
  }

  function stop() {
    calls.push("stop");
    inner.stop();
    // The worker's stop clears its reset hold (D-06); mirror that so a spent
    // hold cannot leak into the first advance after a resume.
    resetHold = null;
    flush();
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
    load, input, attachAudio, flush, audioFailed,
    copyMedia, importMedia, captureSnapshot, restoreSnapshot, stop, release, shutdown, terminate, close,
  };
}
