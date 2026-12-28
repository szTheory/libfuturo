// SPDX-License-Identifier: Apache-2.0
// In-process host: owns the core, the pacer, wasm memory and media, and speaks
// the core-protocol vocabulary as direct calls. Imports nothing: the release
// folder digest-renames every sibling, so the player injects createPacer,
// protocol and loadGlue.
export function createInProcessHost({ createPacer, protocol, loadGlue, onEvent }) {
  let epoch = 0;
  // Every load attempt gets a token so a newer attempt supersedes an older one;
  // `epoch` is published only when an attempt succeeds (D-08, WR-05).
  let sequence = 0;
  let seq = 0;
  let advances = 0;
  let core = null;
  let loadedName = null;
  let pacer = null;
  let geometry = null;
  let width = 0;
  let height = 0;
  let closed = false;
  // The last media generation this host published to its caller (D-17). The
  // player mirrors media bytes; a generation change is the only copy trigger.
  let publishedMediaGeneration = null;
  // The accepted descriptor's media import cap, or null when it declared none.
  let mediaMaxBytes = null;
  // One module instance per system; a failed load forgets only that system.
  const corePromises = new Map();

  const emit = event => onEvent(event);

  // A C string for a runtime id, freed by the caller.
  function writeString(module, text) {
    const size = module.lengthBytesUTF8(text) + 1;
    const pointer = module._malloc(size);
    if (!pointer) throw new Error("no memory for the core configuration");
    module.stringToUTF8(text, pointer, size);
    return pointer;
  }

  // NTSC NES keeps the bridge default, including on the pinned hosted build.
  function createCore(module, descriptor, regionName, attached) {
    let profilePointer = 0;
    let configurationPointer = 0;
    try {
      if (descriptor.name === "nes" && regionName === "pal") {
        profilePointer = writeString(module, "nesturbator-pal-v1");
      } else if (descriptor.profiles) {
        const entry = descriptor.profiles?.[regionName];
        if (!entry) throw new Error("unknown region");
        profilePointer = writeString(module, entry.profile);
        configurationPointer = writeString(module, attached ? entry.savekey : entry.play);
      }
      return module._lfweb_create(profilePointer, configurationPointer);
    } finally {
      if (profilePointer) module._free(profilePointer);
      if (configurationPointer) module._free(configurationPointer);
    }
  }

  function insert(bytes) {
    const pointer = core._malloc(bytes.length || 1);
    if (!pointer) return -1;
    try {
      core.HEAPU8.set(bytes, pointer);
      return core._lfweb_load(pointer, bytes.length);
    } finally {
      core._free(pointer);
    }
  }

  function bridgeText(name) {
    const getter = core?.[name];
    if (typeof getter !== "function") return null;
    try {
      const pointer = getter();
      if (typeof pointer !== "number") return null;
      return core.UTF8ToString(pointer);
    } catch {
      return null;
    }
  }

  function bridgeNumber(name) {
    const getter = core?.[name];
    if (typeof getter !== "function") return null;
    try {
      const value = getter();
      return typeof value === "number" ? value : null;
    } catch {
      return null;
    }
  }

  // The core's media generation, or null when the bridge has no getter.
  function mediaGeneration() {
    return bridgeNumber("_lfweb_media_generation");
  }

  // Recorded with every save; never compared as a compatibility gate.
  function readProvenance() {
    return {
      coreId: bridgeText("_lfweb_core_id"),
      coreVersion: bridgeText("_lfweb_core_version"),
      buildId: bridgeText("_lfweb_build_id"),
      profileId: bridgeText("_lfweb_profile_id"),
      configurationId: bridgeText("_lfweb_configuration_id"),
      apiRevision: bridgeNumber("_lfweb_api_revision"),
      behaviourRevision: bridgeNumber("_lfweb_behavior_revision"),
    };
  }

  // A trapped wasm instance cannot be used again; the next load makes a new one.
  function discardCore(name = loadedName) {
    if (name !== null) corePromises.delete(name);
    loadedName = null;
    core = null;
  }

  function loadGlueFor(descriptor) {
    const name = descriptor.name;
    if (!corePromises.has(name)) {
      const loading = Promise.resolve()
        .then(() => loadGlue(descriptor))
        .catch(error => {
          corePromises.delete(name);
          throw error;
        });
      corePromises.set(name, loading);
    }
    return corePromises.get(name);
  }

  async function load(bytes, options = {}) {
    const { system: descriptor, region, attached, ready } = options;
    if (closed) return { ok: false, code: "stopped", detail: "closed" };
    const mine = ++sequence;
    if (!(bytes instanceof Uint8Array) || !descriptor) {
      return { ok: false, code: "failed", detail: "startup", status: -1 };
    }
    // The player's pre-read check stays the first guard; this is the protocol limit.
    if (!protocol.withinMaxBytes(bytes, descriptor.maxBytes)) {
      return { ok: false, code: "limit", detail: "the file is too large" };
    }
    let module;
    try {
      module = await loadGlueFor(descriptor);
    } catch {
      return { ok: false, code: "failed", detail: "startup", status: -1 };
    }
    // Today's worklet load sits between the glue import and the core create.
    await ready;
    if (mine !== sequence) return { ok: false, code: "stopped", detail: "superseded" };

    let status;
    try {
      status = createCore(module, descriptor, region, attached);
      if (status !== 0 && descriptor.name === "nes" && region === "pal") {
        return { ok: false, code: "unsupported", detail: "PAL cartridges are not supported", status };
      }
      if (status !== 0 || module._lfweb_audio_rate() !== descriptor.audioRate) {
        throw new Error("core profile mismatch");
      }
    } catch {
      discardCore(descriptor.name);
      return { ok: false, code: "failed", detail: "startup", status: -1 };
    }
    core = module;
    try {
      status = insert(bytes);
    } catch {
      discardCore(descriptor.name);
      return { ok: false, code: "failed", detail: "startup", status: -1 };
    }
    if (status !== 0) {
      const code = status === 2 ? "unsupported" : status === 3 ? "limit" : "failed";
      return { ok: false, status, code, detail: "unreadable" };
    }

    loadedName = descriptor.name;
    advances = 0;
    // The import cap comes from the descriptor; a load without one is unbounded.
    mediaMaxBytes = Number.isInteger(descriptor.mediaMaxBytes) ? descriptor.mediaMaxBytes : null;
    pacer = createPacer({ fpsNum: module._lfweb_fps_num(), fpsDen: module._lfweb_fps_den() });
    width = module._lfweb_width();
    height = module._lfweb_height();
    const num = module._lfweb_par_num();
    const den = module._lfweb_par_den();
    geometry = { width, height, parNum: num, parDen: den };
    const fps = { num: module._lfweb_fps_num(), den: module._lfweb_fps_den() };
    // D-08: assign the epoch only once this attempt has installed its core.
    epoch += 1;
    // D-17: one media snapshot after insert, so the caller's save decision does
    // not need a second round trip. The copy owns its bytes.
    const media = copyMedia();
    publishedMediaGeneration = mediaGeneration();
    return {
      ok: true, epoch, system: descriptor.name, geometry, fps,
      provenance: readProvenance(), media,
    };
  }

  // `reset` is the player's remaining console-switch hold: the first `frames`
  // advances in this tick carry `bits`, the rest do not. Without it, `buttons`
  // is forwarded unchanged, so every other bit still reaches every advance.
  function tick({ nowMs, buttons, audio, reset, fastForward = false } = {}) {
    if (closed || !core) return;
    // A tick after stop() starts fresh: the pacer was reset, so this is one frame.
    let frames;
    try {
      frames = pacer ? pacer.framesDue(nowMs, fastForward) : 0;
    } catch {
      return;
    }
    // The next exact frame boundary, computed from the same timestamp the pacer
    // just consumed. Every path after this returns it so the worker's deadline
    // chain keeps ticking even when this tick advanced nothing or the core halted.
    const nextDeadline = pacer ? pacer.nextDeadline(nowMs) : null;
    if (frames <= 0) return nextDeadline;
    const heldBits = reset && Number.isInteger(reset.bits) ? reset.bits : 0;
    const heldFrames = reset && Number.isInteger(reset.frames) ? reset.frames : 0;
    try {
      for (let index = 0; index < frames; index += 1) {
        // The hold is spent per advance, so a catch-up tick cannot hold the
        // switch down for every advance it owes (WR-01).
        const held = index < heldFrames ? heldBits : 0;
        const samples = core._lfweb_advance(buttons | held);
        if (samples < 0) throw new Error("halted");
        // A silent frame still counts as an advance for the import guard.
        advances += 1;
        if (samples > 0 && audio && !fastForward) {
          // Views are re-read each call (memory can grow) and the copy is owned
          // by the receiver.
          const start = core._lfweb_audio() / 2;
          const copy = core.HEAP16.slice(start, start + samples);
          emit({ type: "audio", epoch, seq: (seq += 1), samples: copy });
        }
      }
      const start = core._lfweb_video();
      emit({
        type: "frame",
        epoch,
        seq: (seq += 1),
        advances,
        width,
        height,
        // Borrowed until the handler returns; the player copies it (D-07).
        pixels: core.HEAPU8.subarray(start, start + width * height * 4),
      });
      // D-17: after the frame, publish one media event when the generation moved.
      // The event order inside a tick is audio, then frame, then media. A copy
      // the core refuses (unsupported media) emits nothing.
      const generation = mediaGeneration();
      if (generation !== null && generation !== publishedMediaGeneration) {
        const copied = copyMedia();
        if (copied.ok) {
          emit({
            type: "media",
            epoch,
            seq: (seq += 1),
            bytes: copied.bytes,
            extent: copied.extent,
            identity: copied.identity,
            generation: copied.generation,
          });
          publishedMediaGeneration = copied.generation;
        }
      }
    } catch {
      // Never call _lfweb_destroy on a trap: only close() does.
      discardCore();
      // Every event, including an unsolicited stop, carries epoch and seq so
      // the host's own isValidEvent accepts it (WR-02).
      emit({ type: "stopped", epoch, seq: (seq += 1), reason: "stopped" });
      return nextDeadline;
    }
    return nextDeadline;
  }

  function copyMedia() {
    if (!core) return { ok: false, status: 2, code: "unsupported", epoch };
    // A core without the media bridge (a synthetic or non-battery build) has no
    // media to copy. Treat it as unsupported instead of failing the whole load.
    if (typeof core._lfweb_media_copy !== "function") {
      return { ok: false, status: 2, code: "unsupported", epoch };
    }
    const status = core._lfweb_media_copy();
    if (status !== 0) {
      // 2 is unsupported; 3/4 are the size limits; 1 (invalid argument) is a
      // plain failure, mirroring the insert status mapping (IN-02).
      const code = status === 2 ? "unsupported"
        : status === 3 || status === 4 ? "limit" : "failed";
      return { ok: false, status, code, epoch };
    }
    const extent = core._lfweb_media_extent();
    const pointer = core._lfweb_media();
    // Everything the caller needs is sliced out now, before any later allocation.
    const bytes = core.HEAPU8.slice(pointer, pointer + extent);
    return {
      ok: true,
      status,
      bytes,
      extent,
      identity: bridgeText("_lfweb_media_identity"),
      generation: core._lfweb_media_generation(),
      epoch,
    };
  }

  function importMedia(bytes, rtcSeconds) {
    if (!core || !(bytes instanceof Uint8Array)) {
      return { ok: false, status: 1, code: "failed", epoch };
    }
    const generation = core._lfweb_media_generation();
    // D-10: the cap is enforced here too, before _malloc, so the worker boundary
    // never allocates for an oversized payload even if the validator is bypassed.
    if (mediaMaxBytes !== null && bytes.length > mediaMaxBytes) {
      return {
        ok: false,
        status: 1,
        generation,
        code: "limit",
        detail: "the save is too large",
        epoch,
      };
    }
    if (!protocol.canImportMedia(advances)) {
      return {
        ok: false,
        status: 1,
        generation,
        code: "refused",
        detail: "the game has already advanced",
        epoch,
      };
    }
    const pointer = core._malloc(bytes.length || 1);
    if (!pointer) return { ok: false, status: 1, generation, code: "failed", epoch };
    try {
      core.HEAPU8.set(bytes, pointer); // re-read after _malloc: memory can grow
      let status = core._lfweb_media_import(pointer, bytes.length);
      if (status === 0 && rtcSeconds && bridgeText("_lfweb_media_identity").endsWith("-rtc-v1")) {
        status = core._lfweb_rtc_catch_up(rtcSeconds);
      }
      const reply = { ok: status === 0, status, generation: core._lfweb_media_generation(), epoch };
      if (status !== 0) {
        reply.code = "refused";
        reply.detail = "the media import was refused";
      }
      return reply;
    } finally {
      core._free(pointer);
    }
  }

  function stop() {
    pacer?.reset();
  }

  // The snapshot surface. A core without the bridge routes is unsupported, not
  // a failure of the game: the caller reports "not available" and keeps playing.
  // No path here changes the machine except a successful restore.
  function snapshotStatus(status) {
    return status === 2 ? "unsupported" : status === 3 || status === 4 ? "limit" : "failed";
  }

  function snapshotSize() {
    if (!core) return { ok: false, status: 1, code: "failed", epoch };
    if (typeof core._lfweb_snapshot_size !== "function") {
      return { ok: false, status: 2, code: "unsupported", epoch };
    }
    let required;
    try {
      required = core._lfweb_snapshot_size();
    } catch {
      return { ok: false, status: 1, code: "failed", epoch };
    }
    // The bridge returns the required byte count, or a negative lf_status.
    if (!Number.isInteger(required) || required <= 0) {
      const status = Number.isInteger(required) && required < 0 ? -required : 1;
      return { ok: false, status, code: snapshotStatus(status), epoch };
    }
    if (required > protocol.SNAPSHOT_MAX_BYTES) {
      return { ok: false, status: 3, code: "limit", epoch };
    }
    return { ok: true, size: required, epoch };
  }

  function captureSnapshot() {
    const sized = snapshotSize();
    if (!sized.ok) return sized;
    if (typeof core._lfweb_snapshot_capture !== "function"
        || typeof core._lfweb_snapshot !== "function"
        || typeof core._lfweb_snapshot_extent !== "function") {
      return { ok: false, status: 2, code: "unsupported", epoch };
    }
    const status = core._lfweb_snapshot_capture();
    if (status !== 0) {
      return { ok: false, status, code: snapshotStatus(status), epoch };
    }
    const extent = core._lfweb_snapshot_extent();
    if (!Number.isInteger(extent) || extent <= 0 || extent > protocol.SNAPSHOT_MAX_BYTES) {
      return { ok: false, status: 1, code: "failed", epoch };
    }
    const pointer = core._lfweb_snapshot();
    // The slice owns its bytes before any later allocation can move the heap.
    const bytes = core.HEAPU8.slice(pointer, pointer + extent);
    return { ok: true, status, bytes, extent, epoch };
  }

  function restoreSnapshot(bytes) {
    if (!core || !(bytes instanceof Uint8Array) || bytes.length === 0) {
      return { ok: false, status: 1, code: "failed", epoch };
    }
    if (bytes.length > protocol.SNAPSHOT_MAX_BYTES) {
      return { ok: false, status: 3, code: "limit", epoch };
    }
    if (typeof core._lfweb_snapshot_restore !== "function") {
      return { ok: false, status: 2, code: "unsupported", epoch };
    }
    const pointer = core._malloc(bytes.length || 1);
    if (!pointer) return { ok: false, status: 1, code: "failed", epoch };
    try {
      core.HEAPU8.set(bytes, pointer); // re-read after _malloc: memory can grow
      const status = core._lfweb_snapshot_restore(pointer, bytes.length);
      const reply = { ok: status === 0, status, epoch };
      if (status !== 0) {
        // A malformed or incompatible snapshot is refused, not a host failure:
        // the active machine is untouched and the caller may keep playing.
        reply.code = status === 1 ? "refused" : snapshotStatus(status);
        reply.detail = "the save state was refused";
      }
      return reply;
    } finally {
      core._free(pointer);
    }
  }

  // The pacer's next frame boundary without running a tick. `startProducing`
  // calls this before any tick has run so the first wake is already on the grid.
  function nextDeadline(nowMs) {
    return pacer ? pacer.nextDeadline(nowMs) : null;
  }

  function close() {
    if (closed) return;
    closed = true;
    try {
      core?._lfweb_destroy();
    } catch {
      // The instance may already be gone.
    }
    core = null;
    corePromises.clear();
    // Invalidate the published epoch and any in-flight load attempt.
    sequence += 1;
    epoch += 1;
    loadedName = null;
    pacer = null;
    publishedMediaGeneration = null;
    mediaMaxBytes = null;
  }

  return {
    load, tick, nextDeadline, copyMedia, importMedia, snapshotSize,
    captureSnapshot, restoreSnapshot, stop, close,
  };
}
