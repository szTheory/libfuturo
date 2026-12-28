// SPDX-License-Identifier: Apache-2.0
// The core worker: owns the emulator core, the pacer, the production timer and
// a bounded video pool. Imports nothing at parse time — every module URL arrives
// in `init` because the release folder digest-renames every sibling.
// `loadModule(url)` is the only way it imports anything. Node has no worker
// global, so the bootstrap at the bottom never runs under node:test.
//
// Production runs on the worker's own setTimeout deadline chain (D-09). Each
// wake calls the in-process host's pacer once, appends each advance's samples to
// a bounded pending buffer, and releases up to `ceil(RING_TARGET /
// AUDIO_CHUNK_MAX)` 192-sample chunks on the transferred audio port. The chain
// wakes at the pacer's next exact frame deadline (one console period, ~16.68 ms),
// not on a fixed millisecond interval, so advancing emissions land on the
// console grid. The worklet's reports anchor a fill estimate that gates release;
// a failed or closed port disables release but never stops the core.
const PRODUCE_RETRY_MS = 4; // fallback only when the host returns no finite deadline
const PENDING_CAPACITY = 4096; // ~85 ms; the hard pending-buffer bound (D-13)
const AUDIO_STALE_MS = 200; // two missed 64 ms reports (D-12, Q5)
const RESET_HOLD_FRAMES = 6; // the 7800 reset hold, spent per advance (D-17)
// The worklet's ring target in samples (24 ms at 48 kHz; RING_TARGET in
// audio-worklet.mjs). The worker needs only this one constant to gate release.
const RING_TARGET = 1152;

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

  // Production state (D-09, D-14). `running` is true between the first input
  // after a successful load and stop/load/close/shutdown; the chain is one
  // setTimeout deadline at a time. The latest input is coalesced, never queued.
  let running = false;
  let timer = null;
  let latest = { buttons: 0, reset: false, audio: false };
  // The press-edge latch (D-02, D-03): a button pressed and released between two
  // wakes is still applied to exactly one advance. `previousButtons` is the last
  // ordered mask, so the ordered `input` stream is enough and no protocol field
  // is needed. The latch is one integer, not a queue. The production window is
  // now one console period (~16.68 ms); D-05's conclusion still holds, because a
  // human cannot produce two distinct taps of the same button inside one window,
  // and a same-button press and release inside one window still collapse to one
  // advance since the latch is one bitmask.
  let latched = 0;
  let previousButtons = 0;
  // The 7800 reset hold: the worker owns it and spends it per advance from the
  // frame event's cumulative `advances` (D-17). The bits come from the loaded
  // system's init entry; NES has none.
  let resetFrames = 0;
  let resetBits = 0;
  let lastAdvances = 0;
  // The frame-time window (D-09): the worker clock and cumulative advance count
  // at each frame emission, bounded at the protocol's FRAME_TIMES_MAX. It rides
  // the existing ring, so cadence is measured from the worker's own clock and no
  // per-frame state reaches the main thread.
  const frameTimes = [];

  // The pending audio buffer (D-11, D-13): a linear Int16Array window with the
  // oldest unsent samples discarded on overflow, counted in `audioOverflow`.
  const pending = new Int16Array(PENDING_CAPACITY);
  let pendingStart = 0;
  let pendingEnd = 0;
  let audioOverflow = 0;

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
  // The worker clock when the current port was installed (or production last
  // started with no report yet), so a worklet that never sends its first report
  // is caught instead of filling a dead port forever (T-21-06, WR-03).
  let attachedAt = 0;
  // Samples sent since the last report, for the fill estimate (D-12).
  let sentSinceReport = 0;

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
      // Copied before send, like the tails. `emitRing` returns early with no
      // worklet report yet, so no frame time exists until a successful audio
      // attach and the worklet's first report; the cadence run depends on that.
      frameTimes: frameTimes.slice(),
      ...(audioFailed ? { failed: true } : {}),
      ...(audioStale ? { stale: true } : {}),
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
      // Carried here too so a failed ring still validates and the measurement
      // never sees a ring without the optional field.
      frameTimes: frameTimes.slice(),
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
  // failed; no exception crosses the boundary (D-22). Returns true on success.
  function sendAudio(samples) {
    if (!audioPort || audioFailed) return false;
    try {
      // releaseChunks owns a fresh slice; transferring its buffer is a move, not
      // a copy. The wire field is `samples` (the spike-proven shape).
      audioPort.postMessage({ seq: audioSeq, sentAt: Date.now(), samples }, [samples.buffer]);
      audioSeq += 1;
      return true;
    } catch {
      markAudioFailed();
      return false;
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

  function clearPending() {
    pendingStart = 0;
    pendingEnd = 0;
  }

  // Append an advance's samples to the bounded pending buffer. On overflow the
  // oldest unsent samples are discarded (keep the freshest) and counted (D-13).
  function appendPending(samples) {
    if (!(samples instanceof Int16Array) || samples.length === 0) return;
    if (pendingStart === pendingEnd) clearPending();
    let incoming = samples;
    if (incoming.length > PENDING_CAPACITY) {
      const drop = incoming.length - PENDING_CAPACITY;
      audioOverflow += drop;
      incoming = incoming.subarray(drop);
    }
    let count = pendingEnd - pendingStart;
    if (count + incoming.length > PENDING_CAPACITY) {
      const drop = count + incoming.length - PENDING_CAPACITY;
      pendingStart += drop;
      audioOverflow += drop;
      count -= drop;
    }
    // Compact before appending when the tail would run past the buffer.
    if (pendingEnd + incoming.length > PENDING_CAPACITY) {
      pending.copyWithin(0, pendingStart, pendingStart + count);
      pendingStart = 0;
      pendingEnd = count;
    }
    pending.set(incoming, pendingEnd);
    pendingEnd += incoming.length;
  }

  // Estimate the ring's fill from the last report plus what has been sent since,
  // minus what the audio clock has consumed. `workerAt` is the worker's clock at
  // report receipt, never the report's own `at` (D-12). Null before any report.
  function estimateFill() {
    if (!lastReport) return null;
    const consumed = Math.max(0, (now() - lastReport.workerAt) * lastReport.sampleRate / 1000);
    return lastReport.fill + sentSinceReport - consumed;
  }

  // Release up to the full ring target this wake. Release only below the target;
  // release freely before the first report; never release while stale or failed.
  // A trailing partial is sent immediately rather than held (D-11, W7). The
  // bound is `ceil(RING_TARGET / AUDIO_CHUNK_MAX)` = six 192-sample chunks = 1152
  // samples = 24 ms, exactly the ring target: a ~16.68 ms wake produces about 801
  // samples, and the old four chunks (768) were 33 short per frame, draining the
  // ring about 2 ms per second. The chunk bound is the protocol's AUDIO_CHUNK_MAX,
  // its single definition; the slice below is always 1-192 samples, so no local
  // re-validation is needed (N4).
  function releaseChunks() {
    if (!audioPort || audioFailed || audioStale) return;
    const maxChunks = Math.ceil(RING_TARGET / protocol.AUDIO_CHUNK_MAX);
    for (let count = 0; count < maxChunks; count += 1) {
      const available = pendingEnd - pendingStart;
      if (available <= 0) return;
      const fill = estimateFill();
      if (fill !== null && fill >= RING_TARGET) return;
      const size = Math.min(protocol.AUDIO_CHUNK_MAX, available);
      const chunk = pending.slice(pendingStart, pendingStart + size);
      pendingStart += size;
      if (!sendAudio(chunk)) return;
      sentSinceReport += size;
    }
  }

  // A report that does not advance `currentFrame` across two receipts while the
  // worklet is still reporting means a frozen audio clock: mark failed instead
  // of filling the ring (N3). A flush snapshot is exempt.
  function onReport(message) {
    const previous = lastReport;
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
    sentSinceReport = 0;
    audioStale = false;
    const frozen = message.flush !== true && previous !== null
      && previous.currentFrame === message.currentFrame;
    if (frozen) markAudioFailed();
    else emitRing();
  }

  // After the first report, two missed 64 ms reports mark audio stale: pause
  // release and carry `stale: true` on the ring. Stale is not failed (D-12).
  // A port that never sends its first report has no ring to carry `stale`, so
  // it fails instead: otherwise nothing reaches the player and no retry control
  // appears (T-21-06, WR-03).
  function checkStale() {
    if (!audioPort || audioStale || audioFailed) return;
    const since = lastReport ? lastReport.workerAt : attachedAt;
    if (now() - since <= AUDIO_STALE_MS) return;
    if (lastReport) {
      audioStale = true;
      emitRing();
      return;
    }
    markAudioFailed();
  }

  // One production wake: read the worker clock once, advance the core through
  // the pacer, release chunks, then reschedule at the pacer's next exact frame
  // deadline (D-09). A failed port does not stop the chain; only
  // stop/load/close/shutdown do.
  function wake() {
    timer = null;
    if (!running) return;
    const at = now();
    checkStale();
    let deadline = null;
    try {
      deadline = host.tick({
        nowMs: at,
        // The sample is taken once per wake, immediately before the first
        // advance: the current mask plus any press edge latched since the last
        // advance. A catch-up wake applies it to up to four advances, which is
        // the documented staleness limit (D-04).
        buttons: latest.buttons | latched,
        audio: latest.audio,
        fastForward: latest.fastForward,
        reset: resetFrames > 0 ? { bits: resetBits, frames: resetFrames } : undefined,
      });
    } catch {
      // The host catches its own core traps; ignore a transport-level throw.
    }
    releaseChunks();
    // The deadline is on the grid; the fresh now() in the delay subtracts the
    // advance work, so a slow wake never shifts the grid forward. A host that
    // returns no finite deadline falls back to a short retry instead of stopping.
    if (running) {
      const delay = Number.isFinite(deadline) ? Math.max(0, deadline - now()) : PRODUCE_RETRY_MS;
      timer = setTimer(wake, delay);
    }
  }

  function startProducing() {
    if (running) return;
    running = true;
    const at = now();
    // A fresh worklet gets a fresh report window: production may start long
    // after the port was attached (a load while the page was hidden).
    if (lastReport === null) attachedAt = at;
    // The first wake is the pacer's next deadline. The pacer was reset at load
    // with `owed = frameMs / 2`, so the first wake is half a console period away
    // and its `framesDue` is the pacer's reset branch, returning one frame.
    const deadline = host ? host.nextDeadline(at) : null;
    const delay = Number.isFinite(deadline) ? Math.max(0, deadline - at) : PRODUCE_RETRY_MS;
    timer = setTimer(wake, delay);
  }

  function stopProducing() {
    running = false;
    if (timer !== null) {
      clearTimer(timer);
      timer = null;
    }
  }

  // A focus loss or a new game must not inherit a held bit: the current mask, the
  // press edge, the previous mask and the reset hold release together, so no
  // press survives a stop even when no later input arrives (D-06).
  function clearInput() {
    latest = { buttons: 0, reset: false, audio: false };
    latched = 0;
    previousButtons = 0;
    resetFrames = 0;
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
        // While release is disabled the samples have nowhere to go, and a retry
        // would replay them ungated before the new worklet's first report; drop
        // them instead of building that backlog (CR-01).
        if (audioFailed || audioStale) return;
        appendPending(event.samples);
        return;
      }
      case "frame": {
        // The cumulative count moves before the pool check, so a skipped frame
        // still lets the caller report the host's true advances (D-07). The
        // reset hold is spent per advance from this cumulative count (D-17).
        advances = event.advances;
        // A frame event is emitted only after at least one advance, so it is the
        // proof the latched press was applied; clear it here, before the pool
        // check, so a skipped frame still consumes the edge exactly once (D-03).
        // A wake that advances nothing emits no frame event, so the latch
        // survives to the next wake.
        latched = 0;
        // Record the emission on the worker clock, bounded by the protocol
        // constant so the bound has one definition (D-09). The page's arrival
        // time is never used: this is the clock production runs on.
        frameTimes.push({ at: now(), advances: event.advances });
        if (frameTimes.length > protocol.FRAME_TIMES_MAX) frameTimes.shift();
        if (resetFrames > 0) {
          const spent = Math.max(0, event.advances - lastAdvances);
          resetFrames = Math.max(0, resetFrames - spent);
        }
        lastAdvances = event.advances;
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
    stopProducing();
    clearPending();
    // A new game cannot inherit a press from the previous one (D-06).
    clearInput();
    lastAdvances = 0;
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
      lastAdvances = 0;
      // A new instance starts a new advance sequence. The frame-time window is
      // the same sequence on the worker clock, so a stale entry (advances from
      // the previous game, often in the thousands) beside the new game's from 1
      // would make `emulatedFps` a delta across the reset and break the ring's
      // `frameTimes.at(-1).advances === ring.advances` invariant (WR-01).
      frameTimes.length = 0;
      // The 7800 reset bits travel in the init systems entry; NES declares none.
      resetBits = Number.isInteger(entry.resetBits) ? entry.resetBits : 0;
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

  // `input` is fire-and-forget: validate, coalesce the latest mask, arm the reset
  // hold, and start the production chain on the first input after a successful
  // load. The in-process host's pacer computes the frames; the worker never
  // calls framesDue itself and never reads a display timestamp (D-09, D-16).
  function onInput(command) {
    const rejection = protocol.commandRejection(command);
    if (rejection) {
      emitError(rejection);
      return;
    }
    if (!host || command.epoch !== epoch) return;
    // The press edge survives the release: a button that is pressed and released
    // between two wakes still reaches exactly one advance (D-02, D-03). The
    // bitwise ops are exact for these masks; the latch is one integer.
    latched |= command.buttons & ~previousButtons;
    previousButtons = command.buttons;
    const fastForward = command.fastForward === true;
    if (fastForward && !latest.fastForward) {
      clearPending();
      flushAudio();
    }
    latest = { buttons: command.buttons, reset: command.reset === true, audio: command.audio, fastForward };
    if (command.reset === true) resetFrames = RESET_HOLD_FRAMES;
    if (epoch > 0) startProducing();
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
    sentSinceReport = 0;
    lastReport = null;
    // The new worklet's report window starts now (T-21-06, WR-03).
    attachedAt = now();
    // A retry must not replay the audio that accumulated while release was
    // disabled: release is ungated until the new worklet's first report, so a
    // stale backlog would spike the ring past its target (CR-01).
    clearPending();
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
      if (isReport(message)) onReport(message);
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
      result = host.importMedia(command.bytes, command.rtcSeconds);
    } catch {
      result = { ok: false, code: "failed" };
    }
    // Post the import payload without transferring it: the player still owns it.
    reply(command.id, result);
  }

  // A capture reads the live machine and transfers the bridge's own copy; the
  // core keeps running. The reply carries the live epoch, so the adapter drops
  // a capture that outlived its load.
  function onSnapshotCapture(command) {
    const rejection = protocol.commandRejection(command, { epoch });
    if (rejection) {
      reply(command.id, { ok: false, code: rejection });
      return;
    }
    let result;
    try {
      result = host.captureSnapshot();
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

  // A restore is a request/response command with no payload transfer: the
  // player still owns the bytes. A refused restore is a value, never a throw.
  function onSnapshotRestore(command) {
    const rejection = protocol.commandRejection(command, { epoch });
    if (rejection) {
      reply(command.id, { ok: false, code: rejection });
      return;
    }
    let result;
    try {
      result = host.restoreSnapshot(command.bytes);
    } catch {
      result = { ok: false, code: "failed" };
    }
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
    stopProducing();
    detachAudio();
    clearPending();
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
      case "snapshot-capture":
        return onSnapshotCapture(command);
      case "snapshot-restore":
        return onSnapshotRestore(command);
      case "flush":
        return onFlush(command);
      case "attachAudio":
        return onAttachAudio(command);
      case "audioFailed":
        return onAudioFailed(command);
      case "stop":
        if (protocol.commandRejection(command)) return emitError("protocol");
        // Stop flushes and halts production but keeps the port attached (B3).
        stopProducing();
        clearPending();
        // Release the held state so no key or pad bit survives a focus loss even
        // if no later input arrives (D-06).
        clearInput();
        try {
          host?.stop();
        } catch {
          // stop is idempotent; a trapped core is discarded by the host.
        }
        flushAudio();
        return;
      case "close":
        if (protocol.commandRejection(command)) return emitError("protocol");
        stopProducing();
        clearPending();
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
      audioOverflow,
      pending: pendingEnd - pendingStart,
      running,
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
