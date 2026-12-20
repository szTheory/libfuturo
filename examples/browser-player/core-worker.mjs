// SPDX-License-Identifier: Apache-2.0
// The core worker: owns the emulator core, the pacer and a bounded video pool.
// Imports nothing at parse time — every module URL arrives in `init` because the
// release folder digest-renames every sibling. `loadModule(url)` is the only way
// it imports anything. Node has no worker global, so the bootstrap at the bottom
// never runs under node:test.
//
// This plan (21-01) lands the v3 command surface and the audio port seam with a
// deliberately simple advance path: each `input` drives one host tick on the
// injected clock and each advance's samples go to the attached port as one
// chunk. Plan 21-02 replaces that with the timer producer, the pending buffer
// and 192-sample chunking; the injected clock seams are already here for it.
export function createWorkerCore({
  post,
  loadModule,
  now = () => performance.now(),
  setTimer = (fn, ms) => setTimeout(fn, ms),
  clearTimer = id => clearTimeout(id),
}) {
  // Worker lifecycle state (D-03, D-04).
  let protocol = null;
  let pacing = null;
  let hostModule = null;
  let host = null;
  let systems = null;
  let assetBase = null;
  let initReceived = false;
  let ready = false;
  let finished = false;
  // The published epoch is the last successful load's; every reply and event
  // carries it so the adapter can drop a superseded one (D-06, WR-05).
  let epoch = 0;
  let seq = 0;
  let advances = 0;
  // The worker's own monotonic counter tags its errors; the adapter only
  // requires an integer, not a contiguous one (D-07).
  let skipped = 0;
  let releasesDropped = 0;
  // The video pool: three ArrayBuffers of one frame, allocated per successful
  // load and discarded on a new load or close (D-08).
  const slots = [];
  let poolBytes = 0;
  // The accepted descriptor's media import cap, or null when it declared none.
  let mediaMaxBytes = null;

  // Production state (D-14). 21-02 replaces this with the timer producer; here
  // `started` is only bookkeeping and every accepted input is forwarded.
  let started = false;
  let latest = { buttons: 0, reset: false, audio: false };

  // The audio port (D-01, D-02, D-21, D-22). The worker is the sole sender of
  // both audio and audio control on the transferred node port; reports and tail
  // echoes come back on the entangled end and reach the main thread only as a
  // `ring` event.
  let audioPort = null;
  let audioFailed = false;
  let audioStale = false;
  let audioSeq = 0;
  let audioFailures = 0;
  let tails = [];
  let lastReport = null;

  // The injected timer seams are unused in 21-01 (the producer is 21-02) but are
  // part of the factory contract the fake worker and the goldens build on (D-26).
  void setTimer;
  void clearTimer;

  // Always an explicit transfer list: postMessage(message, undefined) throws in
  // some engines (D-03).
  function send(message, transfer) {
    post(message, transfer ?? []);
  }

  function reply(id, result) {
    send({ id, ...result }, []);
  }

  // An error is a value; a fire-and-forget command that fails posts this and
  // never throws across the boundary (D-09).
  function emitError(code) {
    send({ type: "error", epoch, seq: (seq += 1), code }, []);
  }

  // A worklet report is the integer ring state; an echo is one chunk's send and
  // receipt timestamps (D-03). The echo never carries a fill.
  function isEcho(message) {
    return Number.isInteger(message.seq)
      && Number.isFinite(message.sentAt)
      && Number.isFinite(message.seenAt)
      && message.fill === undefined;
  }

  function isReport(message) {
    return Number.isInteger(message.fill)
      && Number.isInteger(message.underruns)
      && Number.isInteger(message.drops);
  }

  // The last report's integer counters, or zeros before the first report, so a
  // failed ring event still satisfies the validator (W5).
  function audioCounters() {
    const report = lastReport;
    const int = value => (Number.isInteger(value) ? value : 0);
    return {
      fill: int(report?.fill),
      underruns: int(report?.underruns),
      drops: int(report?.drops),
      received: int(report?.received),
      currentFrame: int(report?.currentFrame),
      sampleRate: int(report?.sampleRate),
      at: int(report?.at),
    };
  }

  function emitRing() {
    if (!lastReport) return;
    send({
      type: "ring",
      epoch,
      seq: (seq += 1),
      advances,
      ...audioCounters(),
      tails: tails.slice(),
      ...(audioFailed ? { failed: true } : {}),
    }, []);
  }

  function emitFailedRing() {
    send({
      type: "ring",
      epoch,
      seq: (seq += 1),
      advances,
      ...audioCounters(),
      tails: tails.slice(),
      failed: true,
    }, []);
  }

  // Audio failure never fails the game: stop releasing, keep the core advancing
  // silently, and emit one `ring { failed: true }` (D-21). Counted once.
  function markAudioFailed() {
    if (audioFailed) return;
    audioFailed = true;
    audioFailures += 1;
    emitFailedRing();
  }

  // Every audio send is guarded: a throw is caught, counted and marks audio
  // failed; no exception crosses the boundary (D-22).
  function sendAudio(samples) {
    if (!audioPort || audioFailed) return;
    if (!(samples instanceof Int16Array)) return;
    try {
      // The host already sliced a fresh Int16Array; transferring its buffer is a
      // move, not a copy. The wire field is `samples` (the spike-proven shape).
      audioPort.postMessage({ seq: audioSeq, sentAt: Date.now(), samples }, [samples.buffer]);
      audioSeq += 1;
    } catch {
      markAudioFailed();
    }
  }

  // Forward a flush on the current audio port, guarded (no port is a no-op). It
  // reaches the worklet in the same FIFO order as the pushes (D-18).
  function flushAudio() {
    if (!audioPort) return;
    try {
      audioPort.postMessage({ flush: true });
    } catch {
      markAudioFailed();
    }
  }

  function detachAudio() {
    if (!audioPort) return;
    try {
      audioPort.onmessage = null;
      audioPort.close();
    } catch {
      // Already gone.
    }
    audioPort = null;
  }

  // The glue loader mirrors the player's: import the module by URL, then call
  // its default factory with locateFile mapping only *.wasm to the manifest URL.
  async function loadGlue(descriptor) {
    const asset = systems?.[descriptor.name]
      ?? (descriptor.name === "bin" ? systems?.a78 : undefined);
    if (!asset) throw new Error("no core module for this system");
    const glue = await loadModule(new URL(asset.module, assetBase).href);
    return glue.default({
      locateFile: file => new URL(
        file.endsWith(".wasm") && asset.wasm ? asset.wasm : file, assetBase).href,
    });
  }

  // Maps a host event to the transport. Borrowed wasm memory is copied into a
  // pool buffer before the buffer is transferred (D-08); the wasm heap itself is
  // never in a transfer list.
  function mapEvent(event) {
    if (!event || typeof event !== "object") return;
    switch (event.type) {
      case "audio": {
        // The worker is the sole sender: no sample reaches the main thread.
        sendAudio(event.samples);
        return;
      }
      case "frame": {
        // The cumulative count moves before the pool check, so a skipped frame
        // still lets the caller report the host's true advances (D-07).
        advances = event.advances;
        const index = slots.findIndex(entry => entry.state === "free");
        if (index < 0) {
          skipped += 1;
          return;
        }
        const slot = slots[index];
        // A frame whose length does not match the pool buffer is skipped and
        // counted, never copied short into the slot.
        const pixels = event.pixels;
        if (!(pixels instanceof Uint8Array) || pixels.byteLength !== slot.buffer.byteLength) {
          skipped += 1;
          return;
        }
        // event.pixels is a subarray of the wasm heap; copy it into the pool.
        const view = new Uint8Array(slot.buffer);
        view.set(pixels);
        slot.state = "sent";
        // The slot remembers the epoch that owns it, so a late release from a
        // superseded load cannot re-enter the pool. The frame carries the slot
        // and its pool generation, because a returned buffer cannot be matched
        // by identity across a transfer (WR-01).
        slot.epoch = epoch;
        send({ ...event, pixels: view, slot: index, pool: slot.epoch }, [slot.buffer]);
        return;
      }
      case "media": {
        // The host copied the bytes; transfer that copy. An event with no bytes
        // is forwarded without a transfer list.
        const bytes = event.bytes;
        const transferable = bytes instanceof Uint8Array && bytes.byteLength > 0;
        send({ ...event }, transferable ? [bytes.buffer] : []);
        return;
      }
      default:
        // error and stopped are forwarded unchanged.
        send({ ...event }, []);
    }
  }

  function allocatePool(geometry, owner) {
    slots.length = 0;
    poolBytes = 0;
    const size = geometry && Number.isInteger(geometry.width) && Number.isInteger(geometry.height)
      ? geometry.width * geometry.height * 4
      : 0;
    if (!(size > 0)) return;
    poolBytes = size;
    for (let index = 0; index < 3; index += 1) {
      // A new load replaces the pool, so a late release of an old buffer finds
      // no slot with its pool generation and is counted as dropped rather than
      // entering the new one.
      slots.push({ buffer: new ArrayBuffer(size), state: "free", epoch: owner });
    }
  }

  function closeHost() {
    try {
      host?.close();
    } catch {
      // The instance may already be gone.
    }
    slots.length = 0;
    poolBytes = 0;
  }

  async function onInit(message) {
    if (initReceived) return;
    initReceived = true;
    let loadedProtocol;
    try {
      loadedProtocol = await loadModule(message.protocolUrl);
    } catch {
      send({ type: "ready", protocolVersion: "", ok: false, code: "protocol" }, []);
      return;
    }
    protocol = loadedProtocol;
    // A stale or wrong protocol build must fail closed, not throw past the
    // ready reply and leave the adapter waiting forever (WR-02).
    if (!protocol || typeof protocol.isValidWorkerMessage !== "function"
        || typeof protocol.PROTOCOL_VERSION !== "string"
        || !protocol.isValidWorkerMessage(message)
        || message.protocolVersion !== protocol.PROTOCOL_VERSION) {
      send({
        type: "ready",
        protocolVersion: typeof protocol?.PROTOCOL_VERSION === "string" ? protocol.PROTOCOL_VERSION : "",
        ok: false,
        code: "protocol",
      }, []);
      return;
    }
    try {
      [pacing, hostModule] = await Promise.all([
        loadModule(message.pacingUrl),
        loadModule(message.hostUrl),
      ]);
    } catch {
      send({ type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: false, code: "protocol" }, []);
      return;
    }
    systems = message.systems;
    assetBase = message.assetBase;
    try {
      if (typeof hostModule?.createInProcessHost !== "function"
          || typeof pacing?.createPacer !== "function") {
        throw new Error("the host module is incomplete");
      }
      host = hostModule.createInProcessHost({
        createPacer: pacing.createPacer,
        protocol,
        loadGlue,
        onEvent: mapEvent,
      });
    } catch {
      // A host module without the factory would otherwise throw outside every
      // try and hang startup (WR-02).
      send({ type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: false, code: "protocol" }, []);
      return;
    }
    ready = true;
    send({ type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: true }, []);
  }

  async function onLoad(command) {
    // No epoch option: a reload must never be refused as stale (research §8.5).
    const rejection = protocol.commandRejection(command);
    if (rejection) {
      reply(command.id, { ok: false, code: rejection });
      return;
    }
    const entry = systems?.[command.system];
    if (!entry) {
      reply(command.id, { ok: false, code: "protocol" });
      return;
    }
    // A load stops production and flushes, but the audio port stays attached:
    // the player calls stop() at the start of every load and halt and attaches
    // once (B3). Detaching here would silence pause/resume and game switches.
    started = false;
    flushAudio();
    // The host reads `name`; the init payload keys the systems table by it.
    const descriptor = { ...entry, name: command.system };
    let result;
    try {
      result = await host.load(command.bytes, {
        system: descriptor,
        region: command.region,
        attached: command.attached,
      });
    } catch {
      result = { ok: false, code: "failed" };
    }
    if (finished) return;
    if (result.ok) {
      epoch = result.epoch;
      advances = 0;
      mediaMaxBytes = Number.isInteger(descriptor.mediaMaxBytes) ? descriptor.mediaMaxBytes : null;
      allocatePool(result.geometry, epoch);
    }
    const message = { id: command.id, ...result };
    // The reply's media snapshot is the host's own copy; transfer it. The
    // cartridge bytes are never transferred, so the sender's copy survives.
    if (result.ok && result.media && result.media.bytes instanceof Uint8Array) {
      send(message, [message.media.bytes.buffer]);
    } else {
      send(message, []);
    }
  }

  // `input` is fire-and-forget: validate, coalesce the latest mask, and drive
  // one host tick on the injected clock. The in-process host's pacer computes
  // the frames; the worker never calls framesDue itself and never reads a
  // display timestamp (D-09, D-16).
  function onInput(command) {
    const rejection = protocol.commandRejection(command);
    if (rejection) {
      emitError(rejection);
      return;
    }
    if (!host || command.epoch !== epoch) return;
    // Latest mask wins, no queue. The reset hold is spent by the producer in
    // 21-02 (D-17); here the latest reset flag is only retained.
    latest = { buttons: command.buttons, reset: command.reset === true, audio: command.audio };
    if (!started && epoch > 0) started = true;
    host.tick({ nowMs: now(), buttons: latest.buttons, audio: latest.audio });
  }

  function onFlush(command) {
    const rejection = protocol.commandRejection(command);
    if (rejection) {
      emitError(rejection);
      return;
    }
    if (command.epoch !== epoch) return;
    flushAudio();
  }

  function onAudioFailed(command) {
    const rejection = protocol.commandRejection(command);
    if (rejection) {
      emitError(rejection);
      return;
    }
    if (command.epoch !== epoch) return;
    markAudioFailed();
  }

  // Install the transferred node port: detach any previous port, clear the
  // failed/stale flags and report baseline so a retry re-enables release, keep
  // the last 32 tails, and answer by id (D-01, D-04, Q2).
  function onAttachAudio(command) {
    if (!command || typeof command !== "object") return;
    const rejection = protocol.commandRejection(command);
    if (rejection || !command.port || typeof command.port.postMessage !== "function") {
      // A malformed attach still answers by id so the adapter never hangs.
      if (Number.isInteger(command.id)) {
        send({ type: "audioAttached", id: command.id, ok: false }, []);
      }
      return;
    }
    detachAudio();
    const port = command.port;
    audioPort = port;
    audioFailed = false;
    audioStale = false;
    audioSeq = 0;
    lastReport = null;
    tails = [];
    port.onmessage = ({ data: message }) => {
      // A message from a detached port is unreachable: the handler is inert once
      // another port has replaced this one (N8).
      if (port !== audioPort) return;
      if (!message || typeof message !== "object") return;
      if (isEcho(message)) {
        tails.push({ seq: message.seq, sentAt: message.sentAt, seenAt: message.seenAt });
        if (tails.length > 32) tails.shift();
        return;
      }
      if (isReport(message)) {
        // Store the worker clock at receipt, never the worklet's `at` (D-12).
        lastReport = {
          fill: message.fill,
          underruns: message.underruns,
          drops: message.drops,
          received: message.received,
          currentFrame: message.currentFrame,
          sampleRate: message.sampleRate,
          at: message.at,
          workerAt: now(),
        };
        emitRing();
      }
    };
    try {
      port.start();
    } catch {
      // A port without start() is still usable for sends in a test stand-in.
    }
    send({ type: "audioAttached", id: command.id, ok: true }, []);
  }

  function onCopyMedia(command) {
    const rejection = protocol.commandRejection(command, { epoch });
    if (rejection) {
      reply(command.id, { ok: false, code: rejection });
      return;
    }
    let result;
    try {
      result = host.copyMedia({ mode: command.mode });
    } catch {
      result = { ok: false, code: "failed" };
    }
    const message = { id: command.id, ...result };
    if (result.ok && result.bytes instanceof Uint8Array) {
      send(message, [message.bytes.buffer]);
    } else {
      send(message, []);
    }
  }

  function onImportMedia(command) {
    const rejection = protocol.commandRejection(command, {
      epoch, advances, mediaMaxBytes,
    });
    if (rejection) {
      reply(command.id, { ok: false, code: rejection });
      return;
    }
    let result;
    try {
      result = host.importMedia(command.bytes);
    } catch {
      result = { ok: false, code: "failed" };
    }
    // Post the import payload without transferring it: the player still owns it.
    reply(command.id, result);
  }

  function onRelease(message) {
    const buffer = message.buffer;
    // A returned buffer cannot be matched by identity across a transfer, so the
    // adapter echoes the slot and pool generation the frame was sent with.
    // Anything else — a double release, a wrong slot, or a buffer from a
    // superseded pool — is dropped and counted, never thrown (D-08, WR-01).
    if (!(buffer instanceof ArrayBuffer) || poolBytes <= 0 || buffer.byteLength !== poolBytes) {
      releasesDropped += 1;
      return;
    }
    const slot = Number.isInteger(message.slot) ? slots[message.slot] : undefined;
    if (!slot || slot.state !== "sent" || slot.epoch !== message.pool) {
      releasesDropped += 1;
      return;
    }
    slot.buffer = buffer;
    slot.state = "free";
  }

  async function onShutdown() {
    if (finished) return;
    detachAudio();
    closeHost();
    finished = true;
    send({ type: "closed" }, []);
  }

  async function onCommand(command) {
    if (!ready) {
      // Commands before a successful ready are dropped; a request is answered.
      if (command.id !== undefined) reply(command.id, { ok: false, code: "protocol" });
      return;
    }
    switch (command.type) {
      case "load":
        return onLoad(command);
      case "input":
        return onInput(command);
      case "copyMedia":
        return onCopyMedia(command);
      case "importMedia":
        return onImportMedia(command);
      case "flush":
        return onFlush(command);
      case "attachAudio":
        return onAttachAudio(command);
      case "audioFailed":
        return onAudioFailed(command);
      case "stop":
        if (protocol.commandRejection(command)) return emitError("protocol");
        // Stop flushes and halts production but keeps the port attached (B3).
        started = false;
        try {
          host?.stop();
        } catch {
          // stop is idempotent; a trapped core is discarded by the host.
        }
        flushAudio();
        return;
      case "close":
        if (protocol.commandRejection(command)) return emitError("protocol");
        detachAudio();
        closeHost();
        return;
      default:
        // An unknown command type is an error value, never a throw.
        emitError("protocol");
    }
  }

  async function handle(message) {
    if (finished) return;
    if (!message || typeof message !== "object") return;
    if (message.type === "init") return onInit(message);
    if (message.type === "release") return onRelease(message);
    if (message.type === "shutdown") return onShutdown(message);
    if (message.type === "ready" || message.type === "closed") return;
    return onCommand(message);
  }

  // Serialise messages so an async load cannot interleave with the next command.
  let chain = Promise.resolve();
  function receive(message) {
    chain = chain.then(() => handle(message)).catch(() => {
      // A handler throw must not leave the adapter waiting forever (D-19,
      // WR-02). Before ready, answer with a negative ready; after, report an
      // error event instead of swallowing it.
      if (!ready) {
        send({
          type: "ready",
          protocolVersion: typeof protocol?.PROTOCOL_VERSION === "string" ? protocol.PROTOCOL_VERSION : "",
          ok: false,
          code: "protocol",
        }, []);
        return;
      }
      emitError("protocol");
    });
    return chain;
  }

  // Tests read the counters directly; this never crosses the boundary.
  function stats() {
    return {
      skipped,
      releasesDropped,
      outstanding: slots.filter(entry => entry.state === "sent").length,
      audioFailures,
    };
  }

  return { receive, stats };
}

// The guarded bootstrap: Node has no worker global, so this module imports
// cleanly in tests. No worker-local error handler is installed; the adapter's
// error path owns failures (D-19).
if (typeof self !== "undefined" && typeof self.postMessage === "function") {
  const core = createWorkerCore({
    post: (message, transfer) => self.postMessage(message, transfer ?? []),
    loadModule: url => import(url),
  });
  self.onmessage = ({ data }) => { void core.receive(data); };
}
