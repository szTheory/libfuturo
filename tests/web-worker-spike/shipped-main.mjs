// SPDX-License-Identifier: Apache-2.0
// Main thread for the shipped-module six-rate gate. It loads the shipped
// worker, protocol, pacer, host, worklet and synthetic core by their manifest
// names, drives the shipped `worker-host.mjs` adapter, and runs a simulated
// display schedule that never touches the audio path. Production starts only on
// the first `input` after a successful load; `startAt` is `Date.now()` because
// the ring's `at` is the worklet's `Date.now()` (D-07, Pitfall 4).

const SAMPLE_RATE = 48000;
const RING_TARGET = 1152; // 24 ms at 48 kHz
const RING_CAPACITY = 4800; // 100 ms at 48 kHz
const REPORT_QUANTA = 24; // about 64 ms at 48 kHz
const BLOCK = { x: 8, y: 8, size: 40 };
const BLOCK_COLORS = ["#000000", "#ffffff"];

async function fetchJson(name) {
  const response = await fetch(new URL(name, location.href), { cache: "no-store" });
  if (!response.ok) throw new Error(`${name}: ${response.status}`);
  return response.json();
}

async function main() {
  const status = document.querySelector("#status");
  const canvas = document.querySelector("#screen");
  const context2d = canvas.getContext("2d");

  // A deterministic visible target. The display simulation repaints it every
  // callback so it stays stable; it is not read by the audio path.
  let blockIndex = 0;
  const paintBlock = () => {
    context2d.fillStyle = BLOCK_COLORS[blockIndex];
    context2d.fillRect(BLOCK.x, BLOCK.y, BLOCK.size, BLOCK.size);
  };
  paintBlock();

  const gate = {
    ready: false,
    done: false,
    runId: null,
    files: null,
    crossOriginIsolated: self.crossOriginIsolated,
    startAt: 0,
    reports: [],
    finalReports: null,
    tails: [],
    errors: [],
    presented: 0,
    refreshHz: 0,
    intervals: 0,
    refreshLabel: "rAF intervals; the real display, not the simulated rate",
  };
  window.__gate = gate;

  // The real display refresh from rAF intervals, separate from the simulated
  // rate. The audio path never reads these.
  let lastFrame = 0;
  const intervals = [];
  let sampled = 0;
  const sample = now => {
    if (lastFrame) intervals.push(now - lastFrame);
    lastFrame = now;
    if (intervals.length > 600) intervals.shift();
    sampled += 1;
    if (intervals.length > 0 && sampled % 30 === 0) {
      const sorted = [...intervals].sort((a, b) => a - b);
      gate.refreshHz = 1000 / sorted[sorted.length >> 1];
      gate.intervals = intervals.length;
    }
    requestAnimationFrame(sample);
  };
  requestAnimationFrame(sample);

  canvas.focus();
  addEventListener("focus", () => canvas.focus());

  const manifest = await fetchJson("manifest.json");
  const schedule = await fetchJson("schedule.json");
  const files = manifest.files;
  gate.files = files;
  gate.runId = schedule.runId ?? null;

  const absolute = name => new URL(name, location.href).href;
  const protocol = await import(absolute(files.coreProtocol));
  const { createWorkerHost } = await import(absolute(files.workerHost));

  // The worker's rolling tail list rides every ring; keep each echo once.
  const seenTails = new Set();
  let adapter;
  adapter = createWorkerHost({
    workerUrl: absolute(files.worker),
    protocol,
    onEvent: event => {
      if (!event || typeof event !== "object") return;
      if (event.type === "ring") {
        gate.reports.push(event);
        if (Array.isArray(event.tails)) {
          for (const tail of event.tails) {
            const key = tail && Number.isInteger(tail.seq) ? tail.seq : null;
            if (key === null || !seenTails.has(key)) {
              if (key !== null) seenTails.add(key);
              // Store the delivery time in ms, matching the Phase 18 tail shape;
              // the worker's tail entry is { seq, sentAt, seenAt }.
              gate.tails.push(tail.seenAt - tail.sentAt);
            }
          }
        }
      } else if (event.type === "frame") {
        // Return the pooled buffer synchronously so the pool never stalls.
        try {
          adapter.release(event.pixels.buffer);
        } catch {
          // The pool may already be gone after teardown.
        }
      }
    },
    init: {
      type: "init",
      protocolVersion: protocol.PROTOCOL_VERSION,
      protocolUrl: absolute(files.coreProtocol),
      pacingUrl: absolute(files.pacing),
      hostUrl: absolute(files.host),
      assetBase: location.href,
      systems: {
        a78: {
          module: absolute(files.syntheticCore),
          wasm: null,
          audioRate: SAMPLE_RATE,
          maxBytes: 1048704,
          mediaMaxBytes: 34816,
          resetBits: 1 << 16,
          profiles: {
            ntsc: {
              profile: "synthetic-ntsc-v1",
              play: "synthetic-play",
              savekey: "synthetic-play-savekey",
            },
          },
        },
      },
    },
  });

  await adapter.ready;

  const context = new AudioContext({ sampleRate: SAMPLE_RATE, latencyHint: "interactive" });
  await context.resume();
  await context.audioWorklet.addModule(absolute(files.audioWorklet));

  // processorOptions carries data only; the node port is transferred to the
  // worker through attachAudio below.
  const node = new AudioWorkletNode(context, "libfuturo-audio", {
    numberOfInputs: 0,
    numberOfOutputs: 1,
    outputChannelCount: [1],
    processorOptions: { target: RING_TARGET, capacity: RING_CAPACITY, reportQuanta: REPORT_QUANTA },
  });
  node.onprocessorerror = event => {
    gate.errors.push(`processorerror: ${event.message ?? "unknown"}`);
  };
  // A zero-gain sink keeps the gate silent; the node may not construct until it
  // is connected to the destination.
  const gain = context.createGain();
  gain.gain.value = 0;
  node.connect(gain);
  gain.connect(context.destination);

  await adapter.attachAudio(node.port);

  const loaded = await adapter.load(new Uint8Array(64), {
    system: "a78", region: "ntsc", attached: false,
  });
  if (!loaded || loaded.ok !== true) {
    throw new Error(`the synthetic core did not load: ${JSON.stringify(loaded)}`);
  }

  // Production starts only on the first `input` after a successful load. The
  // measurement starts here, before the worker's first chunk, so the warm-up is
  // counted from production start rather than page load.
  gate.startAt = Date.now();
  adapter.input({ buttons: 0, audio: true });
  gate.ready = true;

  // Display simulation: presentation callbacks only. The audio path never reads
  // them, and each callback only paints and counts.
  const scheduleStart = performance.now();
  let index = 0;
  const present = () => {
    gate.presented += 1;
    const value = gate.presented & 0xff;
    context2d.fillStyle = `rgb(${value}, ${value}, ${value})`;
    context2d.fillRect(0, 0, canvas.width, canvas.height);
    paintBlock();
  };
  const step = () => {
    const now = performance.now() - scheduleStart;
    while (index < schedule.times.length && schedule.times[index].now <= now) {
      present();
      index += 1;
    }
    if (index < schedule.times.length) {
      setTimeout(step, Math.max(0, schedule.times[index].now - now));
    }
  };
  step();

  // Freeze the measured window first: the shipped worklet's flush resets its
  // ring fill, so the final state is the last periodic report, not the flush.
  // The flush below only releases the audio graph.
  const finish = () => {
    if (gate.done) return;
    gate.finalReports = gate.reports.slice();
    gate.done = true;
    try {
      adapter.flush();
    } catch {
      // The port may already be gone.
    }
  };
  gate.stop = finish;
  gate.terminate = () => {
    try {
      adapter.terminate();
    } catch {
      // Already terminated.
    }
  };

  if (Number.isFinite(schedule.stopAfterSeconds)) {
    setTimeout(finish, schedule.stopAfterSeconds * 1000);
  } else if (schedule.stopAfterSeconds !== null) {
    setTimeout(finish, schedule.seconds * 1000 + 500);
  }

  status.textContent = `running ${schedule.rate} Hz for ${schedule.seconds} s`;
}

main().catch(error => {
  const gate = window.__gate;
  if (gate) {
    gate.errors.push(String(error && error.stack ? error.stack : error));
    gate.done = true;
  }
  const status = document.querySelector("#status");
  if (status) status.textContent = `failed: ${error && error.message ? error.message : error}`;
});
