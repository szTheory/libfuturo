// SPDX-License-Identifier: Apache-2.0
// The core worker: owns the emulator core, the pacer and a bounded video pool.
// Imports nothing at parse time — every module URL arrives in `init` because the
// release folder digest-renames every sibling. `loadModule(url)` is the only way
// it imports anything. Node has no worker global, so the bootstrap at the bottom
// never runs under node:test.
export function createWorkerCore({ post, loadModule }) {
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
  // The worker's own monotonic counter tags the acknowledgement and its errors;
  // the adapter only requires an integer, not a contiguous one (D-07).
  let skipped = 0;
  let releasesDropped = 0;
  // The video pool: three ArrayBuffers of one frame, allocated per successful
  // load and discarded on a new load or close (D-08).
  const slots = [];
  let poolBytes = 0;
  // The accepted descriptor's media import cap, or null when it declared none.
  let mediaMaxBytes = null;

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
        // The host already sliced a fresh Int16Array; transferring its buffer is
        // a move, not a copy.
        send({ ...event }, event.samples instanceof Int16Array ? [event.samples.buffer] : []);
        return;
      }
      case "frame": {
        // The cumulative count moves before the pool check, so a skipped frame
        // still lets the acknowledgement report the host's true advances (D-07).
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

  function onTick(command) {
    const before = advances;
    try {
      const rejection = protocol.commandRejection(command);
      if (rejection) {
        emitError(rejection);
        return;
      }
      if (!host || command.epoch !== epoch) return;
      host.tick({
        nowMs: command.nowMs,
        buttons: command.buttons,
        audio: command.audio,
        reset: command.reset,
      });
    } finally {
      // Exactly one acknowledgement on every path, so the one-tick gate always
      // clears (D-07, D-20).
      send({
        type: "tickDone",
        epoch,
        seq: (seq += 1),
        advances,
        frames: advances - before,
        skipped,
      }, []);
      skipped = 0;
    }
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
      case "tick":
        return onTick(command);
      case "copyMedia":
        return onCopyMedia(command);
      case "importMedia":
        return onImportMedia(command);
      case "stop":
        if (protocol.commandRejection(command)) return emitError("protocol");
        try {
          host?.stop();
        } catch {
          // stop is idempotent; a trapped core is discarded by the host.
        }
        return;
      case "close":
        if (protocol.commandRejection(command)) return emitError("protocol");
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
    if (message.type === "ready" || message.type === "tickDone" || message.type === "closed") return;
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
