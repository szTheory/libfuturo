// SPDX-License-Identifier: Apache-2.0
// Dedicated, same-window host. No launcher, automatic restore or library access.
// Hosted mode is NES only.

// The release manifest names every sibling by role, as it does for boot.mjs, so
// a copy with digest-renamed files and a rewritten manifest runs unchanged.
const manifest = await fetch("./manifest.json", { cache: "no-store" }).then(response => response.json());
const roles = new Map(manifest.files.map(file => [file.role, file.name]));
const named = role => {
  const found = roles.get(role);
  if (!found) throw new Error(`the manifest has no ${role} file`);
  return found;
};
const { createPlayer, gamepadBits, SYSTEMS } = await import(
  new URL(named("player"), document.baseURI).href);
const files = {
  nes: { module: named("nes-module"), wasm: named("nes-wasm") },
  audioWorklet: named("audioWorklet"),
  saveRules: named("saves"),
  pacing: named("pacing"),
  coreProtocol: named("core-protocol"),
  host: named("host"),
  worker: named("worker"),
  workerHost: named("worker-host"),
};

const commands = ["preflight", "load", "set-menu-mode", "status", "identity", "pause", "resume", "end",
  "export-save", "import-save", "flush-save"];
const maxBytes = 16 * 1024 * 1024;
const canvas = document.querySelector("canvas");
const retired = new Map();
const requests = new Set();
let session;
let queue = Promise.resolve();
let menuHeld = false;
let blockedPad = 0;
const blockedKeys = new Set();
const downKeys = new Set();

function emit(type, detail) {
  window.dispatchEvent(new CustomEvent("lf:event", { detail: { contractVersion: 2, type, ...detail } }));
}

function end() {
  session.player?.destroy();
  session.player = null;
  session.state = "ended";
  canvas.hidden = true;
  retired.set(session.id, session.sequence);
}

function pause() {
  session.player.pause();
  session.state = "paused";
  for (const key of downKeys) blockedKeys.add(key);
}

function menuIntent(source) {
  const current = session;
  queue = queue.then(() => {
    if (!current || current !== session || !current.hostMenu || current.state !== "playing") return;
    pause();
    emit("menu-intent", {
      sessionId: current.id, sequence: ++current.sequence, source, state: "paused",
    });
  });
}

window.addEventListener("keydown", event => {
  if (event.code === "Escape") {
    event.preventDefault();
    if (!event.repeat) menuIntent("keyboard");
    return;
  }
  if (!Object.hasOwn(SYSTEMS.nes.keys, event.code)) return;
  downKeys.add(event.code);
  if (session?.state !== "playing" || blockedKeys.has(event.code)) {
    blockedKeys.add(event.code);
    event.preventDefault();
    event.stopImmediatePropagation();
  }
}, true);
window.addEventListener("keyup", event => {
  downKeys.delete(event.code);
  blockedKeys.delete(event.code);
}, true);

function pollPad() {
  const pads = Array.from(navigator.getGamepads?.() ?? []).filter(pad => pad?.mapping === "standard");
  const pad = pads[0];
  const held = Boolean(pad?.buttons[16]?.pressed);
  if (held && !menuHeld) menuIntent("controller");
  menuHeld = held;
  const bits = gamepadBits(pads, "nes");
  if (session?.state !== "playing") blockedPad = bits;
  else blockedPad &= bits;
  requestAnimationFrame(pollPad);
}

async function preflight(bytes) {
  if (!bytes?.length || bytes.length > maxBytes || !(bytes instanceof Uint8Array)) {
    return { ok: false, code: "invalid-bytes" };
  }
  session.player = createPlayer(canvas, {
    hosted: true,
    files,
    selectPad: pads => blockedPad ? [] : pads,
  });
  const loaded = await session.player.load(bytes, { system: "nes" });
  if (!loaded || loaded.system !== "nes") return { ok: false, code: "unsupported" };
  const identity = { contentSha256: loaded.contentSha256, size: bytes.length, system: "nes" };
  if (loaded.persistentMedia && loaded.mediaExtent !== 8192) return { ok: false, code: "unsupported-media" };
  session.media = loaded.persistentMedia ? loaded : null;
  session.keys = new Map();
  session.identity = identity;
  session.state = "staged";
  return { ok: true, identity, persistentMedia: loaded.persistentMedia };
}

function matchesIdentity(value, identity) {
  return value && Object.keys(value).length === 3 && value.system === identity.system &&
    value.size === identity.size && value.contentSha256 === identity.contentSha256;
}

async function digest(bytes) {
  const result = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(result), byte => byte.toString(16).padStart(2, "0")).join("");
}

async function exportSave() {
  const copied = await session.media.copyMedia();
  if (!copied.ok || copied.bytes?.length !== session.media.mediaExtent) throw new Error("media-copy-failed");
  return { identity: session.identity, bytes: copied.bytes, saveSha256: await digest(copied.bytes) };
}

async function importSave(args) {
  if (session.started || session.acknowledged) return { ok: false, code: "import-closed" };
  if (!matchesIdentity(args.identity, session.identity)) return { ok: false, code: "identity-mismatch" };
  if (!(args.bytes instanceof Uint8Array) || args.bytes.length !== session.media.mediaExtent ||
      await digest(args.bytes) !== args.saveSha256) return { ok: false, code: "invalid-save" };
  const result = await session.media.importMedia(args.bytes);
  if (!result.ok) return { ok: false, code: "import-failed" };
  session.acknowledged = args.saveSha256;
  return { ok: true, saveSha256: args.saveSha256 };
}

function publishSave(id, idempotencyKey, save) {
  const sessionId = session.id;
  return new Promise(resolve => {
    const finish = result => {
      clearTimeout(timer);
      window.removeEventListener("lf:save-ack", acknowledge);
      resolve(result);
    };
    const acknowledge = event => {
      const ack = event.detail;
      if (ack?.contractVersion !== 2 || ack.id !== id || ack.sessionId !== sessionId ||
          ack.idempotencyKey !== idempotencyKey || ack.saveSha256 !== save.saveSha256 ||
          typeof ack.ok !== "boolean") return;
      finish(ack.ok ? null : "publication-failed");
    };
    const timer = setTimeout(() => finish("ack-timeout"), 30000);
    window.addEventListener("lf:save-ack", acknowledge);
    emit("save-proposal", { id, sessionId, sequence: ++session.sequence, idempotencyKey, ...save });
  });
}

async function flushSave(id, idempotencyKey) {
  const failure = code => ({ ok: false, result: "failed", idempotencyKey, code });
  if (typeof idempotencyKey !== "string" || !idempotencyKey || idempotencyKey.length > 128) {
    return failure("invalid-key");
  }
  if (session.state !== "paused" || !session.media) return failure("invalid-transition");
  let save;
  try { save = await exportSave(); } catch { return failure("media-copy-failed"); }
  const { saveSha256 } = save;
  const previous = session.keys.get(idempotencyKey);
  if (previous && previous !== saveSha256) return { ...failure("key-conflict"), saveSha256 };
  session.keys.set(idempotencyKey, saveSha256);
  if (session.acknowledged === saveSha256) return { ok: true, result: "unchanged", idempotencyKey, saveSha256 };
  const error = await publishSave(id, idempotencyKey, save);
  if (error) return { ...failure(error), saveSha256 };
  session.acknowledged = saveSha256;
  return { ok: true, result: "confirmed", idempotencyKey, saveSha256 };
}

async function execute(command, args, id, idempotencyKey) {
  const { state, identity } = session;
  if (command === "preflight" && state === "new") return preflight(args.bytes);
  if (command === "end") {
    if (session.media && session.started) {
      if (state !== "paused" || (await exportSave()).saveSha256 !== session.acknowledged) {
        return { ok: false, code: "unflushed-save" };
      }
    }
    end();
    return { ok: true, state: "ended" };
  }
  if (command === "status") return { ok: true, state };
  if (command === "identity") return { ok: true, identity };
  if (command === "load" && state === "staged") {
    if (!matchesIdentity(args.identity, identity)) {
      return { ok: false, code: "identity-mismatch" };
    }
    session.state = "paused";
    canvas.hidden = false;
    return { ok: true, identity, state: "paused" };
  }
  if (command === "set-menu-mode" && state === "paused" && args.mode === "host") {
    session.hostMenu = true;
    return { ok: true, mode: "host" };
  }
  if (command === "resume" && state === "paused" && session.hostMenu) {
    session.started = true;
    canvas.focus();
    session.player.resume();
    session.state = "playing";
    return { ok: true, state: "playing" };
  }
  if (command === "pause" && state === "playing") {
    pause();
    return { ok: true, state: "paused" };
  }
  if (command === "flush-save") return flushSave(id, idempotencyKey);
  if (state === "paused" && session.media) {
    if (command === "export-save") return { ok: true, ...await exportSave() };
    if (command === "import-save") return importSave(args);
  }
  return { ok: false, code: "invalid-transition" };
}

window.addEventListener("lf:command", event => {
  const { contractVersion, id, command, args, idempotencyKey } = event.detail ?? {};
  const sessionId = args?.sessionId;
  if (contractVersion !== 2 || typeof id !== "string" || !id || typeof sessionId !== "string" || !sessionId) return;
  // Copy at receipt, before the first asynchronous boundary.
  const payload = { ...args };
  if ((command === "preflight" || command === "import-save") &&
      args.bytes instanceof Uint8Array && args.bytes.length <= maxBytes) {
    payload.bytes = Uint8Array.from(args.bytes);
  }
  queue = queue.then(async () => {
    if (!retired.has(sessionId) && (!session || session.state === "ended") && command === "preflight") {
      session = { id: sessionId, state: "new", sequence: 0 };
    }
    if (retired.has(sessionId) || session?.id !== sessionId) {
      const sequence = (retired.get(sessionId) ?? 0) + 1;
      retired.set(sessionId, sequence);
      emit("reply", { id, sessionId, sequence, ok: false, code: "stale-session" });
      return;
    }
    let result;
    if (requests.has(id)) result = { ok: false, code: "duplicate-id" };
    else {
      requests.add(id);
      try { result = await execute(command, payload, id, idempotencyKey); }
      catch { result = { ok: false, code: "unsupported" }; }
    }
    const sequence = ++session.sequence;
    if (session.state === "new" && !result.ok) end();
    if (session.state === "ended") retired.set(sessionId, sequence);
    emit("reply", { id, sessionId, sequence, ...result });
  });
});

if (location.search === "?hosted=1" && isSecureContext) {
  pollPad();
  emit("ready", {
    moduleVersion: manifest.moduleVersion,
    capabilities: { hosted: true, systems: ["nes"], menuModes: ["host"], persistentSaveTransfer: true, maxBytes, commands },
  });
}
