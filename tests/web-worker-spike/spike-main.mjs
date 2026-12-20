// SPDX-License-Identifier: Apache-2.0
// Main thread for the worker spike: load the digested modules from the
// manifest, start the audio worklet, hand the node port to the worker, and run
// a simulated display schedule that never touches the audio path. The page also
// paints a deterministic block on ArrowLeft/ArrowRight for the key-to-picture
// probe and measures the real display refresh from rAF intervals; neither
// touches the audio path.

const SAMPLE_RATE = 48000;
const RING_TARGET = 1152; // 24 ms at 48 kHz
const RING_CAPACITY = 4800; // 100 ms at 48 kHz
const REPORT_QUANTA = 24; // about 64 ms at 48 kHz
const CHUNK = 192; // 4 ms at 48 kHz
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

  // A deterministic visible target for the key-to-picture probe. The display
  // simulation repaints it every callback so it stays stable except on a key.
  let blockIndex = 0;
  const paintBlock = () => {
    context2d.fillStyle = BLOCK_COLORS[blockIndex];
    context2d.fillRect(BLOCK.x, BLOCK.y, BLOCK.size, BLOCK.size);
  };
  paintBlock();

  const manifest = await fetchJson("manifest.json");
  const schedule = await fetchJson("schedule.json");
  const files = manifest.files;

  const spike = {
    ready: false,
    done: false,
    runId: schedule.runId ?? null,
    files,
    crossOriginIsolated: self.crossOriginIsolated,
    sampleRate: 0,
    contextState: "",
    startAt: 0,
    reports: [],
    finalReports: null,
    tails: [],
    errors: [],
    presented: 0,
    keys: [],
    paints: [],
    refreshHz: 0,
    intervals: 0,
    refreshLabel: "rAF intervals; the real display, not the simulated rate",
  };
  window.__spike = spike;

  let resolveDone;
  const donePromise = new Promise(resolve => {
    resolveDone = resolve;
  });

  // Key handler: a deterministic block change, no audio access.
  addEventListener("keydown", event => {
    if (event.repeat) return;
    if (event.code !== "ArrowLeft" && event.code !== "ArrowRight") return;
    blockIndex = (blockIndex + 1) % BLOCK_COLORS.length;
    paintBlock();
    const at = performance.now();
    spike.keys.push({ code: event.code, at });
    requestAnimationFrame(() => spike.paints.push({ code: event.code, at: performance.now() }));
  }, true);

  // Real display refresh from rAF intervals, separate from the simulated rate.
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
      spike.refreshHz = 1000 / sorted[sorted.length >> 1];
      spike.intervals = intervals.length;
    }
    requestAnimationFrame(sample);
  };
  requestAnimationFrame(sample);

  canvas.focus();
  addEventListener("focus", () => canvas.focus());

  const context = new AudioContext({ sampleRate: SAMPLE_RATE, latencyHint: "interactive" });
  spike.sampleRate = context.sampleRate;
  if (context.sampleRate !== SAMPLE_RATE) {
    spike.errors.push(`sampleRate ${context.sampleRate}, expected ${SAMPLE_RATE}`);
  }
  await context.resume();
  spike.contextState = context.state;

  await context.audioWorklet.addModule(new URL(files.worklet, location.href).href);

  // processorOptions carries data only. A MessagePort there would throw
  // DataCloneError; the node port below is the transfer route.
  const node = new AudioWorkletNode(context, "spike", {
    numberOfInputs: 0,
    numberOfOutputs: 1,
    outputChannelCount: [1],
    processorOptions: { target: RING_TARGET, capacity: RING_CAPACITY, reportQuanta: REPORT_QUANTA },
  });
  node.onprocessorerror = event => {
    spike.errors.push(`processorerror: ${event.message ?? "unknown"}`);
  };
  // A zero-gain sink keeps the spike silent; the node may not construct until
  // it is connected to the destination.
  const gain = context.createGain();
  gain.gain.value = 0;
  node.connect(gain);
  gain.connect(context.destination);

  const worker = new Worker(new URL(files.worker, location.href).href, { type: "module" });
  const session = `${Date.now()}-${Math.random().toString(16).slice(2)}`;
  worker.onerror = event => {
    spike.errors.push(`worker: ${event.message ?? "unknown"}`);
  };
  worker.onmessage = ({ data }) => {
    if (!data || typeof data.type !== "string") return;
    if (data.session !== undefined && data.session !== session) return;
    if (data.type === "report") spike.reports.push(data);
    else if (data.type === "tails") spike.tails.push(...data.values);
    else if (data.type === "error") spike.errors.push(data.message);
    else if (data.type === "done") {
      // Freeze the sample set at stop. The worker posts the final worklet
      // snapshot before `done`, so the end state is sampled at stop and no
      // post-stop report can enter the measurement.
      spike.finalReports = spike.reports.slice();
      spike.done = true;
      resolveDone();
    }
  };

  // The measurement starts here, before the worker's first chunk, so the
  // warm-up is counted from production start rather than page load.
  spike.startAt = Date.now();
  worker.postMessage({
    type: "start",
    session,
    port: node.port,
    syntheticCoreUrl: new URL(files.syntheticCore, location.href).href,
    config: { chunk: CHUNK, target: RING_TARGET, capacity: RING_CAPACITY, reportQuanta: REPORT_QUANTA },
  }, [node.port]);
  // The main thread must not touch node.port after the transfer.

  // Stop posts the worker's stop message and resolves when the final report
  // and tail arrive. A 3 s cap keeps a stuck worker from hanging the runner.
  const stop = () => {
    if (spike.done) return Promise.resolve();
    worker.postMessage({ type: "stop" });
    return Promise.race([
      donePromise,
      new Promise(resolve => setTimeout(resolve, 3000)),
    ]);
  };
  spike.stop = stop;
  spike.terminate = () => worker.terminate();

  // Display simulation: presentation callbacks only. The audio path never reads
  // them, and each callback only paints and counts. The block is repainted so
  // the key-to-picture probe sees a stable target.
  spike.ready = true;
  const scheduleStart = performance.now();
  let index = 0;
  const present = () => {
    spike.presented += 1;
    const value = spike.presented & 0xff;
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

  // A number auto-stops after that many seconds; null leaves the run open for
  // the runner to stop it after a capture.
  if (Number.isFinite(schedule.stopAfterSeconds)) {
    setTimeout(() => { void stop(); }, schedule.stopAfterSeconds * 1000);
  } else if (schedule.stopAfterSeconds !== null) {
    setTimeout(() => { void stop(); }, schedule.seconds * 1000 + 500);
  }

  status.textContent = `running ${schedule.rate} Hz for ${schedule.seconds} s`;
}

main().catch(error => {
  const spike = window.__spike;
  if (spike) {
    spike.errors.push(String(error && error.stack ? error.stack : error));
    spike.done = true;
  }
  const status = document.querySelector("#status");
  if (status) status.textContent = `failed: ${error && error.message ? error.message : error}`;
});
