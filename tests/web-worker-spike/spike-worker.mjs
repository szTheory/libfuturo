// SPDX-License-Identifier: Apache-2.0
// Module worker for the worker spike: owns a synthetic core and a 4 ms
// producer clock, and is the sole sender on the transferred worklet port. The
// display never drives it.

let session = null;
let port = null;
let core = null;
let running = false;
let timer = null;
let nextAt = 0;
let seq = 0;
let chunk = 192;
let tails = [];
// The measurement window closes at stop: `stopped` drops any worklet report
// that was not requested as the final flush snapshot. `started` is true once
// start() has installed the port handler, so a stop that arrives during the
// async import is honored by start() after it completes. `closed` makes the
// teardown idempotent, and `flushResolve` receives the final snapshot.
let stopped = false;
let started = false;
let closed = false;
let stopRequested = false;
let finishing = null;
let flushResolve = null;

function post(message) {
  self.postMessage(message);
}

self.onerror = event => {
  post({ type: "error", session, message: event.message ?? String(event) });
};

function stopProducing() {
  running = false;
  if (timer !== null) {
    clearTimeout(timer);
    timer = null;
  }
}

function tick() {
  timer = null;
  if (!running) return;
  const now = performance.now();
  let produced = 0;
  // Bounded catch-up: after a hitch, at most two chunks, never a burst.
  while (nextAt <= now && produced < 2) {
    const samples = new Int16Array(chunk).fill(16384);
    core._lfweb_advance(0); // exercise the _lfweb_* boundary; the return is unused
    const t0Date = Date.now();
    port.postMessage({ seq, session, t0Date, samples }, [samples.buffer]);
    seq += 1;
    nextAt += 4;
    produced += 1;
  }
  timer = setTimeout(tick, Math.max(0, nextAt - performance.now()));
}

function validEcho(message) {
  return Number.isInteger(message.seq) &&
    Number.isFinite(message.t0Date) &&
    Number.isFinite(message.t1);
}

function validReport(message) {
  return Number.isInteger(message.fill) &&
    Number.isInteger(message.underruns) &&
    Number.isInteger(message.drops);
}

async function start(data) {
  stopProducing();
  if (typeof data.syntheticCoreUrl !== "string" || !data.syntheticCoreUrl) {
    throw new Error("start needs a syntheticCoreUrl");
  }
  if (!data.port || typeof data.port.postMessage !== "function") {
    throw new Error("start needs a transferred port");
  }
  const config = data.config ?? {};
  chunk = Number.isInteger(config.chunk) && config.chunk > 0 ? config.chunk : 192;

  session = data.session ?? null;
  port = data.port;
  seq = 0;
  tails = [];
  stopped = false;
  started = false;
  closed = false;
  stopRequested = false;
  finishing = null;
  flushResolve = null;

  const module = await import(data.syntheticCoreUrl);
  core = await module.default();
  core._lfweb_create();

  port.onmessage = ({ data: message }) => {
    if (!message || typeof message !== "object") return;
    // Ignore unknown shapes and any message from a superseded session.
    if (message.session !== undefined && message.session !== session) return;
    if (validEcho(message)) {
      tails.push(message.t1 - message.t0Date);
      return;
    }
    if (validReport(message)) {
      // Once the window is closed only the requested final snapshot counts;
      // a periodic report still in flight at stop is dropped.
      if (stopped && message.flush !== true) return;
      post({ type: "report", session, at: Date.now(), ...message });
      if (message.flush === true && flushResolve) {
        const resolve = flushResolve;
        flushResolve = null;
        resolve();
      }
    }
  };
  port.start();
  started = true;

  // A stop that arrived during the async import above: close the window now
  // instead of starting a producer that would never be stopped.
  if (stopRequested) {
    await closeRun();
    return;
  }

  running = true;
  nextAt = performance.now() + 4;
  timer = setTimeout(tick, 4);
}

// Ask the worklet for one final snapshot. A dead or missing worklet resolves
// after a short cap so teardown still posts `tails` and `done`.
function requestFlush() {
  if (!port) return Promise.resolve();
  return new Promise(resolve => {
    const timer = setTimeout(() => {
      if (flushResolve) flushResolve = null;
      resolve();
    }, 500);
    flushResolve = () => {
      clearTimeout(timer);
      resolve();
    };
    port.postMessage({ flush: true });
  });
}

// Close the measurement window once and emit the final tail set and `done`.
function closeRun() {
  if (closed) return finishing ?? Promise.resolve();
  closed = true;
  finishing = (async () => {
    stopProducing();
    stopped = true;
    await requestFlush();
    post({ type: "tails", session, values: tails });
    post({ type: "done", session });
    finishing = null;
  })();
  return finishing;
}

async function finish() {
  stopRequested = true;
  // start() is still awaiting its import; it will call closeRun() when ready.
  if (!started) return;
  await closeRun();
}

// Positive route B: the node port is transferred here. Post one message on it
// (the worklet receives it on the entangled end), then forward the worklet's
// echo to the page.
function portProbe(data) {
  const probePort = data.port;
  if (!probePort || typeof probePort.postMessage !== "function") {
    throw new Error("port-probe needs a transferred port");
  }
  probePort.onmessage = ({ data: message }) => {
    if (message && message.type === "port-ok" && message.route === "to-worker") {
      post({ type: "port-probe", route: "to-worker", ok: true });
    }
  };
  probePort.start();
  probePort.postMessage({ type: "port-ok", route: "to-worker" });
}

// Glue probe: instantiate the existing built glue with an absolute wasm URL and
// call _lfweb_create(). It loads no cartridge, media or frame advance; it only
// answers whether the glue instantiates in a module worker.
async function glueProbe(data) {
  if (typeof data.glueUrl !== "string" || typeof data.wasmUrl !== "string") {
    throw new Error("glue-probe needs glueUrl and wasmUrl");
  }
  const module = await import(data.glueUrl);
  const instance = await module.default({
    locateFile: path => (path.endsWith(".wasm") ? data.wasmUrl : path),
    noInitialRun: true,
  });
  const created = instance._lfweb_create();
  const coreId = instance.UTF8ToString(instance._lfweb_core_id());
  const version = typeof instance._lfweb_core_version === "function"
    ? instance.UTF8ToString(instance._lfweb_core_version()) : null;
  post({ type: "glue", created, coreId, version });
}

self.onmessage = async ({ data }) => {
  if (!data || typeof data.type !== "string") return;
  try {
    if (data.type === "start") await start(data);
    else if (data.type === "stop") await finish();
    else if (data.type === "port-probe") portProbe(data);
    else if (data.type === "glue-probe") await glueProbe(data);
  } catch (error) {
    post({ type: "error", session: data.session ?? session, message: error?.message ?? String(error) });
  }
};
