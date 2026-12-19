// SPDX-License-Identifier: Apache-2.0
// One-page probe for the three open questions: the processorOptions negative
// control, the two positive port routes, and the existing Emscripten glue in a
// module worker. Each check is isolated so one failure does not hide another.

function withTimeout(promise, what, ms = 8000) {
  return Promise.race([
    promise,
    new Promise((_resolve, reject) => {
      setTimeout(() => reject(new Error(`timed out waiting for ${what}`)), ms);
    }),
  ]);
}

async function fetchJson(name) {
  const response = await fetch(new URL(name, location.href), { cache: "no-store" });
  if (!response.ok) throw new Error(`${name}: ${response.status}`);
  return response.json();
}

function workerChannel(worker) {
  const waiters = new Map();
  worker.onmessage = ({ data }) => {
    if (!data || typeof data.type !== "string") return;
    if (data.type === "error") {
      const error = new Error(data.message ?? "worker error");
      for (const waiter of waiters.values()) waiter.reject(error);
      waiters.clear();
      return;
    }
    const waiter = waiters.get(data.type);
    if (waiter) {
      waiters.delete(data.type);
      waiter.resolve(data);
    }
  };
  return {
    wait: type => new Promise((resolve, reject) => waiters.set(type, { resolve, reject })),
  };
}

async function main() {
  const status = document.querySelector("#status");
  const probe = { port: {}, glue: {}, errors: [], done: false };
  window.__probe = probe;

  const manifest = await fetchJson("manifest.json");
  const files = manifest.files;
  const context = new AudioContext({ sampleRate: 48000, latencyHint: "interactive" });
  await context.resume();
  await context.audioWorklet.addModule(new URL(files.worklet, location.href).href);

  const nodeOptions = {
    numberOfInputs: 0,
    numberOfOutputs: 1,
    outputChannelCount: [1],
    processorOptions: { target: 1152, capacity: 4800, reportQuanta: 24 },
  };

  // Negative control: processorOptions is structured-cloned with no transfer
  // list, so a MessagePort there throws DataCloneError.
  try {
    const channel = new MessageChannel();
    new AudioWorkletNode(context, "spike", { processorOptions: { port: channel.port2 } });
    probe.port.negative = { name: "none", message: "no throw" };
  } catch (error) {
    probe.port.negative = { name: error.name, message: error.message };
  }

  // Positive route A: transfer a new port into the worklet through the node port.
  try {
    const channel = new MessageChannel();
    const node = new AudioWorkletNode(context, "spike", nodeOptions);
    node.connect(context.destination);
    const reply = new Promise(resolve => {
      channel.port1.onmessage = ({ data }) => resolve(data);
    });
    channel.port1.start();
    node.port.postMessage({ takePort: channel.port2 }, [channel.port2]);
    const message = await withTimeout(reply, "into-worklet");
    probe.port.intoWorklet = message?.type === "port-ok" && message.route === "into-worklet";
  } catch (error) {
    probe.errors.push(`into-worklet: ${error.message}`);
  }

  // One module worker answers both positive route B and the glue question.
  const worker = new Worker(new URL(files.worker, location.href).href, { type: "module" });
  window.__probeStop = () => worker.terminate();
  const channel = workerChannel(worker);

  // Positive route B: transfer the node port to a worker; the worklet receives
  // the worker's message on the entangled end and echoes it back.
  try {
    const node = new AudioWorkletNode(context, "spike", nodeOptions);
    node.connect(context.destination);
    const reply = channel.wait("port-probe");
    worker.postMessage({ type: "port-probe", port: node.port }, [node.port]);
    const message = await withTimeout(reply, "to-worker");
    probe.port.toWorker = message?.route === "to-worker" && message.ok === true;
  } catch (error) {
    probe.errors.push(`to-worker: ${error.message}`);
  }

  // Glue probe: instantiate the existing built glue with an absolute wasm URL,
  // call the factory and _lfweb_create(). No cartridge, media or advance.
  try {
    const reply = channel.wait("glue");
    worker.postMessage({
      type: "glue-probe",
      glueUrl: new URL(files.glue, location.href).href,
      wasmUrl: new URL(files.wasm, location.href).href,
    });
    const message = await withTimeout(reply, "glue", 15000);
    probe.glue.created = message.created;
    probe.glue.coreId = message.coreId;
    probe.glue.version = message.version ?? null;
  } catch (error) {
    probe.errors.push(`glue: ${error.message}`);
  }

  probe.done = true;
  status.textContent = probe.errors.length === 0 ? "done" : `done with ${probe.errors.length} errors`;
}

main().catch(error => {
  const probe = window.__probe;
  if (probe) {
    probe.errors.push(String(error && error.stack ? error.stack : error));
    probe.done = true;
  }
  const status = document.querySelector("#status");
  if (status) status.textContent = `failed: ${error && error.message ? error.message : error}`;
});
