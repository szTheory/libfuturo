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
let lastReport = null;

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
  lastReport = null;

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
      lastReport = message;
      post({ type: "report", session, at: Date.now(), ...message });
    }
  };
  port.start();

  running = true;
  nextAt = performance.now() + 4;
  timer = setTimeout(tick, 4);
}

function finish() {
  if (!running) return;
  stopProducing();
  if (lastReport) post({ type: "report", session, at: Date.now(), ...lastReport });
  post({ type: "tails", session, values: tails });
  post({ type: "done", session });
}

self.onmessage = async ({ data }) => {
  if (!data || typeof data.type !== "string") return;
  try {
    if (data.type === "start") await start(data);
    else if (data.type === "stop") finish();
  } catch (error) {
    post({ type: "error", session: data.session ?? session, message: error?.message ?? String(error) });
  }
};
