// SPDX-License-Identifier: Apache-2.0
// Main thread for the worker spike: load the digested modules from the
// manifest, start the audio worklet, hand the node port to the worker, and run
// a simulated display schedule that never touches the audio path.

const SAMPLE_RATE = 48000;
const RING_TARGET = 1152; // 24 ms at 48 kHz
const RING_CAPACITY = 4800; // 100 ms at 48 kHz
const REPORT_QUANTA = 24; // about 64 ms at 48 kHz
const CHUNK = 192; // 4 ms at 48 kHz

async function fetchJson(name) {
  const response = await fetch(new URL(name, location.href), { cache: "no-store" });
  if (!response.ok) throw new Error(`${name}: ${response.status}`);
  return response.json();
}

async function main() {
  const status = document.querySelector("#status");
  const canvas = document.querySelector("#screen");
  const context2d = canvas.getContext("2d");

  const manifest = await fetchJson("manifest.json");
  const schedule = await fetchJson("schedule.json");
  const files = manifest.files;

  const spike = {
    ready: false,
    done: false,
    files,
    crossOriginIsolated: self.crossOriginIsolated,
    sampleRate: 0,
    contextState: "",
    startAt: 0,
    reports: [],
    tails: [],
    errors: [],
    presented: 0,
  };
  window.__spike = spike;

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
  spike.stop = () => worker.terminate();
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
    else if (data.type === "done") spike.done = true;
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

  // Display simulation: presentation callbacks only. The audio path never reads
  // them, and each callback only paints and counts.
  spike.ready = true;
  const scheduleStart = performance.now();
  let index = 0;
  const present = () => {
    spike.presented += 1;
    const value = spike.presented & 0xff;
    context2d.fillStyle = `rgb(${value}, ${value}, ${value})`;
    context2d.fillRect(0, 0, canvas.width, canvas.height);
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

  setTimeout(() => {
    worker.postMessage({ type: "stop" });
  }, schedule.seconds * 1000 + 500);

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
