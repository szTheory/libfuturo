// SPDX-License-Identifier: Apache-2.0
"use strict";

// Hidden packaged smoke (PKG-02). It boots the shipped window path with the
// production protocol handler and preload, injects a synthetic iNES cartridge
// through the real intake, waits for the page's own worker signal, evaluates
// the frozen origin / secure context / manifest in the page, and writes a
// path-free JSON receipt. A 60 s watchdog turns a hang into a failure receipt
// and a non-zero exit.
//
// This module requires only node: builtins. It never imports electron; the
// caller passes `app` and `win`, so the runner and the unit table can load the
// pure helpers in plain Node.

const crypto = require("node:crypto");
const fs = require("node:fs");
const path = require("node:path");

const SMOKE_TIMEOUT_MS = 60000;
const SMOKE_FIXTURE_NAME = "smoke-input.nes";
const PLAYER_CEILING_MS = 20000;
const WORKER_CEILING_MS = 20000;
const POLL_INTERVAL_MS = 50;
// The version of the pinned release archive. The desktop pipeline consumes that
// pin, not the current browser-host sources, so this constant stays at the
// published payload version. The boot smoke compares the payload manifest with
// the packaged identity instead, which lets a local source payload (module
// 0.7.0) pass the same shipped checks without weakening the pin.
const PINNED_MODULE_VERSION = "0.10.0";
const EXPECTED_ORIGIN = "app://libfuturo";
const MANIFEST_URL = "app://libfuturo/manifest.json";
// Every stage stays behind --smoke so --smoke-profile and the watchdog are
// inherited; a second argv contract would let them drift.
const SMOKE_STAGES = Object.freeze(["boot", "play-a", "play-b", "play-version", "play-qol"]);

// A synthetic NES image with the iNES magic, one PRG bank, one CHR bank and a
// zeroed body: 24592 bytes. The page's magic check accepts it and the real
// worker starts, which is the shipped signal the smoke asserts.
function syntheticNesImage() {
  const header = Buffer.from([
    0x4e, 0x45, 0x53, 0x1a, // "NES\x1a"
    0x01, // one 16 KiB PRG bank
    0x01, // one 8 KiB CHR bank
    0x00, 0x00, // flags 6 and 7
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // bytes 8-15 (16-byte header)
  ]);
  return Buffer.concat([header, Buffer.alloc(16384), Buffer.alloc(8192)]);
}

// Same assertion shape the Phase 25 gate uses: id, status, expected, observed.
function makeAssertion(id, expected, observed) {
  const status = JSON.stringify(expected) === JSON.stringify(observed) ? "pass" : "fail";
  return { id, status, expected, observed };
}

function summarize(assertions) {
  let pass = 0;
  let fail = 0;
  for (const assertion of assertions) {
    if (assertion.status === "pass") pass += 1;
    else fail += 1;
  }
  return { pass, fail };
}

// A receipt is diagnostic evidence, never a machine record: it carries the
// payload root as the relative name `player`, the identity as
// `player-identity.json` and the profile by mode only. Never a resources path,
// the profile path or the fixture path.
function buildSmokeReceipt(observed = {}) {
  const assertions = [
    makeAssertion("packaged", true, observed.packaged === true),
    makeAssertion("origin", EXPECTED_ORIGIN, observed.origin ?? null),
    // The wordmark is an SVG served through app://; a missing MIME type or a
    // missing asset shows as a broken image while every other check passes.
    // The pinned payload predates the logo, so the assertion applies only to a
    // page that ships a brand image.
    ...(observed.wordmarkPresent === true
      ? [makeAssertion("logo-loaded", true, observed.wordmarkLoaded === true)]
      : []),
    // Both frozen paths are compared against the literal directory names, not
    // the imported constants, so a rename cannot pass. Only booleans cross.
    makeAssertion(
      "user-data",
      true,
      observed.userDataMatches === true && observed.userDataBasename === true,
    ),
    makeAssertion(
      "session-data",
      true,
      observed.sessionDataMatches === true && observed.sessionDataBasename === true,
    ),
    makeAssertion("secure-context", true, observed.secureContext === true),
    makeAssertion("audio-worklet", true, observed.audioWorklet === "function"),
    makeAssertion("web-locks", true, observed.locks === "object"),
    makeAssertion("worker-ready", true, observed.workerReady === true),
    makeAssertion(
      "add-module",
      true,
      Number(observed.addModuleCount) >= 1 && observed.addModuleError === null,
    ),
    makeAssertion("streaming-wasm", true, observed.streamingWasm === true),
    makeAssertion("indexeddb", true, observed.indexedDbPassed === true),
    makeAssertion(
      "saves-enabled",
      true,
      observed.indexedDbPassed === true &&
        observed.saveTextBusy !== true &&
        observed.saveTextUnavailable !== true,
    ),
    makeAssertion(
      "manifest",
      { status: 200, moduleVersion: observed.expectedModuleVersion ?? null },
      {
        status: observed.manifestStatus ?? null,
        moduleVersion: observed.moduleVersion ?? null,
      },
    ),
    makeAssertion(
      "identity",
      { moduleVersion: observed.moduleVersion ?? null, digestMatches: true },
      {
        moduleVersion: observed.identityModuleVersion ?? null,
        digestMatches: observed.digestMatches === true,
      },
    ),
    // Complete means every manifest entry was fetched and digested and none
    // disagreed; zero entries fail closed rather than passing vacuously.
    makeAssertion(
      "manifest-files",
      { checked: true, mismatched: 0 },
      {
        checked:
          Number(observed.manifestFileCount) > 0 &&
          observed.manifestFilesChecked === observed.manifestFileCount,
        mismatched: observed.manifestFilesMismatched ?? null,
      },
    ),
    makeAssertion("csp-page-eval", true, observed.cspPageEvalThrew === true),
    makeAssertion("csp-blob-worker", true, observed.cspBlobBlocked === true),
    makeAssertion(
      "csp-file-fetch",
      true,
      observed.cspFileRejected === true && observed.cspFileViolation === true,
    ),
    makeAssertion("csp-worker-header", true, observed.cspWorkerHeader === true),
    // The probe must have run (instrumented) and the player's own boot after
    // instrumentation must have produced no violation; a vacuous pass is
    // impossible. The name states the scope: violations raised during the
    // initial document parse, before instrumentation, are not observed (IN-07).
    makeAssertion(
      "csp-no-player-boot-violations",
      { instrumented: true, violations: 0 },
      {
        instrumented: observed.cspInstrumented === true,
        violations: observed.cspPlayerViolations ?? null,
      },
    ),
    makeAssertion("receipt-path-free", true, observed.pathFree === true),
  ];
  if (observed.timeout === true) {
    assertions.push(makeAssertion("timeout", true, false));
  }
  if (observed.error === true) {
    assertions.push(makeAssertion("error", null, "run-failed"));
  }
  return {
    schemaVersion: 1,
    stage: observed.stage ?? "boot",
    electron: observed.electron ?? null,
    appVersion: observed.appVersion ?? null,
    payloadRoot: "player",
    identity: "player-identity.json",
    profileMode: observed.profileMode ?? "override",
    assertions,
    summary: summarize(assertions),
  };
}

// The one path-free predicate for receipts. It rejects a macOS home
// (/Users/), a Linux home (/home/ or /root/) and a file: URL, so a receipt that
// carried an absolute path on any supported platform is refused. The runner and
// the artifact recorder import this implementation rather than duplicating it.
function receiptTextIsPathFree(text) {
  if (typeof text !== "string") return false;
  return (
    !/\/Users\//.test(text) &&
    !/\/home\//.test(text) &&
    !/\/root\//.test(text) &&
    !/C:\\+Users/i.test(text) &&
    !/file:/i.test(text)
  );
}

// Structural validation plus the semantic gate the runner relies on: a receipt
// with any failing assertion is not accepted, so a failure receipt can never be
// mistaken for a passing one.
function validateSmokeReceipt(receipt) {
  const errors = [];
  if (!receipt || typeof receipt !== "object") {
    return { ok: false, errors: ["receipt must be an object"] };
  }
  if (receipt.schemaVersion !== 1) errors.push("schemaVersion must be 1");
  if (!Array.isArray(receipt.assertions) || receipt.assertions.length === 0) {
    errors.push("assertions must be a non-empty array");
    return { ok: false, errors };
  }
  for (const assertion of receipt.assertions) {
    if (!assertion || typeof assertion.id !== "string" || assertion.id.length === 0) {
      errors.push("every assertion needs a non-empty id");
      continue;
    }
    if (assertion.status !== "pass" && assertion.status !== "fail") {
      errors.push(`assertion ${assertion.id} status must be pass or fail`);
    }
    if (!Object.prototype.hasOwnProperty.call(assertion, "expected")) {
      errors.push(`assertion ${assertion.id} is missing expected`);
    }
    if (!Object.prototype.hasOwnProperty.call(assertion, "observed")) {
      errors.push(`assertion ${assertion.id} is missing observed`);
    }
  }
  const counts = summarize(receipt.assertions);
  if (receipt.summary?.pass !== counts.pass) errors.push("summary.pass does not match assertions");
  if (receipt.summary?.fail !== counts.fail) errors.push("summary.fail does not match assertions");
  if (counts.fail > 0) errors.push(`receipt has ${counts.fail} failing assertion(s)`);
  return { ok: errors.length === 0, errors };
}

// Write `<file>.part` then rename, so a reader never sees a partial receipt.
function writeReceiptAtomic(file, receipt) {
  const resolved = path.resolve(file);
  fs.mkdirSync(path.dirname(resolved), { recursive: true });
  const part = `${resolved}.part`;
  fs.writeFileSync(part, `${JSON.stringify(receipt, null, 2)}\n`);
  fs.renameSync(part, resolved);
}

function writeReceiptQuietly(file, receipt) {
  if (typeof file !== "string" || file.length === 0) return false;
  try {
    writeReceiptAtomic(file, receipt);
    return true;
  } catch {
    return false;
  }
}

function readJson(file) {
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch {
    return null;
  }
}

function sha256File(file) {
  return crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex");
}

function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

async function pollDataset(win, key, expected, ceilingMs) {
  const deadline = Date.now() + ceilingMs;
  while (Date.now() < deadline) {
    if (!win || win.isDestroyed()) return false;
    let value = null;
    try {
      value = await win.webContents.executeJavaScript(
        `document.documentElement?.dataset?.${key} ?? null`,
        true,
      );
    } catch {
      value = null;
    }
    if (value === expected) return true;
    await sleep(POLL_INTERVAL_MS);
  }
  return false;
}

// Instrument the page before the fixture is injected: count AudioWorklet
// addModule calls and collect securitypolicyviolation events. The gate proved
// this shape; the same code runs here so a packaged pass is the shipped path.
async function instrumentPage(win) {
  const script = `(() => {
    const smoke = { addModuleCount: 0, addModuleError: null, violations: [] };
    document.addEventListener("securitypolicyviolation", event => {
      smoke.violations.push({
        effectiveDirective: event.effectiveDirective,
        blockedURI: event.blockedURI,
      });
    });
    if (typeof AudioWorklet === "function" && AudioWorklet.prototype.addModule) {
      const originalAddModule = AudioWorklet.prototype.addModule;
      AudioWorklet.prototype.addModule = function (...args) {
        smoke.addModuleCount += 1;
        return originalAddModule.apply(this, args).catch(error => {
          smoke.addModuleError = String((error && error.name) || error);
          throw error;
        });
      };
    }
    window.__smoke = smoke;
    return true;
  })()`;
  try {
    return (await win.webContents.executeJavaScript(script, true)) === true;
  } catch {
    return false;
  }
}

async function readInstrumentation(win) {
  try {
    return await win.webContents.executeJavaScript(
      `({
        addModuleCount: window.__smoke?.addModuleCount ?? 0,
        addModuleError: window.__smoke?.addModuleError ?? null,
        violations: (window.__smoke?.violations ?? []).length,
      })`,
      true,
    );
  } catch {
    return { addModuleCount: 0, addModuleError: null, violations: 0 };
  }
}

// The packaged capability set. Every expression is the one the Phase 25 gate
// proved in the packaged shell; the manifest loop digests every entry with
// crypto.subtle and compares both sha256 and byte count.
async function evaluatePage(win) {
  const script = `(async () => {
    let manifestStatus = null;
    let moduleVersion = null;
    let manifestFileCount = 0;
    let manifestFilesChecked = 0;
    let manifestFilesMismatched = 0;
    try {
      const response = await fetch(${JSON.stringify(MANIFEST_URL)}, { cache: "no-store" });
      manifestStatus = response.status;
      let body = null;
      try {
        body = await response.json();
      } catch {}
      moduleVersion = body?.moduleVersion ?? null;
      const files = Array.isArray(body?.files) ? body.files : [];
      manifestFileCount = files.length;
      for (const entry of files) {
        try {
          const fileResponse = await fetch(new URL(entry.name, location.href), { cache: "no-store" });
          const buffer = await fileResponse.arrayBuffer();
          const digest = await crypto.subtle.digest("SHA-256", buffer);
          const hex = [...new Uint8Array(digest)]
            .map(byte => byte.toString(16).padStart(2, "0"))
            .join("");
          manifestFilesChecked += 1;
          if (hex !== entry.sha256 || buffer.byteLength !== entry.bytes) {
            manifestFilesMismatched += 1;
          }
        } catch {
          manifestFilesMismatched += 1;
        }
      }
    } catch {}

    let streamingWasm = false;
    try {
      const response = await fetch(new URL("libfuturo-nes.wasm", location.href), { cache: "no-store" });
      await WebAssembly.compileStreaming(response);
      streamingWasm = true;
    } catch {}

    let indexedDbPassed = false;
    try {
      const sentinel = "libfuturo-smoke-sentinel";
      const open = () => new Promise((resolve, reject) => {
        const request = indexedDB.open("libfuturo-smoke", 1);
        request.onupgradeneeded = () => request.result.createObjectStore("kv");
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      const db = await open();
      await new Promise((resolve, reject) => {
        const tx = db.transaction("kv", "readwrite");
        tx.objectStore("kv").put(sentinel, "sentinel");
        tx.oncomplete = resolve;
        tx.onerror = () => reject(tx.error);
      });
      const read = await new Promise((resolve, reject) => {
        const tx = db.transaction("kv");
        const request = tx.objectStore("kv").get("sentinel");
        request.onsuccess = () => resolve(request.result ?? null);
        request.onerror = () => reject(request.error);
      });
      db.close();
      indexedDbPassed = read === sentinel;
    } catch {}

    const saveText = document.querySelector("#save")?.textContent ?? "";
    const wordmark = document.querySelector("img.rail-symbol") ?? document.querySelector("img.wordmark");
    await new Promise(resolve => {
      if (!wordmark || wordmark.complete) return resolve();
      const done = () => resolve();
      wordmark.addEventListener("load", done, { once: true });
      wordmark.addEventListener("error", done, { once: true });
      setTimeout(done, 1500);
    });
    return {
      origin: location.origin,
      wordmarkPresent: Boolean(wordmark),
      wordmarkLoaded: Boolean(wordmark && wordmark.complete && wordmark.naturalWidth > 0),
      secureContext: isSecureContext === true,
      audioWorklet: typeof AudioWorklet,
      locks: typeof navigator.locks,
      manifestStatus,
      moduleVersion,
      manifestFileCount,
      manifestFilesChecked,
      manifestFilesMismatched,
      streamingWasm,
      indexedDbPassed,
      saveTextBusy: saveText.startsWith("Saves are off in this tab"),
      saveTextUnavailable: saveText.startsWith("Saves aren't available in this browser."),
    };
  })()`;
  try {
    return await win.webContents.executeJavaScript(script, true);
  } catch {
    return {
      origin: null,
      wordmarkPresent: false,
      wordmarkLoaded: false,
      secureContext: false,
      audioWorklet: "undefined",
      locks: "undefined",
      manifestStatus: null,
      moduleVersion: null,
      manifestFileCount: 0,
      manifestFilesChecked: 0,
      manifestFilesMismatched: 0,
      streamingWasm: false,
      indexedDbPassed: false,
      saveTextBusy: false,
      saveTextUnavailable: false,
    };
  }
}

// The Phase 25 CSP negative controls, repeated after the boot window is sealed.
// Each control asserts the bypass was actually attempted and refused; a
// vacuous pass is impossible.
async function evaluateCspControls(win) {
  const script = `(async () => {
    const smoke = window.__smoke ?? { violations: [] };
    const delay = ms => new Promise(resolve => setTimeout(resolve, ms));
    const waitFor = async (predicate, timeoutMs) => {
      const start = Date.now();
      while (Date.now() - start < timeoutMs) {
        if (predicate()) return true;
        await delay(50);
      }
      return false;
    };

    let pageEvalThrew = false;
    try {
      new Function("return 1");
    } catch {
      pageEvalThrew = true;
    }

    const workerStart = (smoke.violations || []).length;
    try {
      const blob = new Blob(["self.postMessage({ replied: true });"], { type: "text/javascript" });
      const url = URL.createObjectURL(blob);
      const worker = new Worker(url);
      worker.onmessage = () => {};
      await waitFor(() => (smoke.violations || []).slice(workerStart).some(entry =>
        entry.effectiveDirective === "worker-src" && entry.blockedURI === "blob"), 3000);
      try { worker.terminate(); } catch {}
      URL.revokeObjectURL(url);
    } catch {}
    const blobBlocked = (smoke.violations || []).slice(workerStart).some(entry =>
      entry.effectiveDirective === "worker-src" && entry.blockedURI === "blob");

    const fileStart = (smoke.violations || []).length;
    let fileRejected = false;
    try {
      await fetch("file:///etc/hosts");
    } catch {
      fileRejected = true;
    }
    await waitFor(() => (smoke.violations || []).slice(fileStart).some(entry =>
      entry.effectiveDirective === "connect-src" && entry.blockedURI === "file"), 3000);
    const fileViolation = (smoke.violations || []).slice(fileStart).some(entry =>
      entry.effectiveDirective === "connect-src" && entry.blockedURI === "file");

    let workerHeader = false;
    try {
      const response = await fetch(new URL("core-worker.mjs", location.href), { cache: "no-store" });
      const header = response.headers.get("content-security-policy");
      workerHeader = typeof header === "string" && header.length > 0;
    } catch {}

    return { pageEvalThrew, blobBlocked, fileRejected, fileViolation, workerHeader };
  })()`;
  try {
    return await win.webContents.executeJavaScript(script, true);
  } catch {
    return {
      pageEvalThrew: false,
      blobBlocked: false,
      fileRejected: false,
      fileViolation: false,
      workerHeader: false,
    };
  }
}

function failureObservation(base, extra) {
  return {
    ...base,
    packaged: false,
    origin: null,
    userDataMatches: false,
    userDataBasename: false,
    sessionDataMatches: false,
    sessionDataBasename: false,
    secureContext: false,
    audioWorklet: "undefined",
    locks: "undefined",
    workerReady: false,
    addModuleCount: 0,
    addModuleError: null,
    streamingWasm: false,
    indexedDbPassed: false,
    saveTextBusy: false,
    saveTextUnavailable: false,
    manifestStatus: null,
    moduleVersion: null,
    identityModuleVersion: null,
    digestMatches: false,
    manifestFileCount: 0,
    manifestFilesChecked: 0,
    manifestFilesMismatched: 0,
    cspInstrumented: false,
    cspPageEvalThrew: false,
    cspBlobBlocked: false,
    cspFileRejected: false,
    cspFileViolation: false,
    cspWorkerHeader: false,
    cspPlayerViolations: 0,
    pathFree: true,
    ...extra,
  };
}

/**
 * Write a failure receipt for a stage this build does not accept and let the
 * caller exit non-zero. The receipt keeps the rejected stage so a harness log
 * names what was refused instead of looking like a silent hang.
 */
function writeRejectedStageReceipt({ receiptPath, base = {}, stage = null }) {
  const receipt = buildSmokeReceipt(failureObservation({ ...base, stage }, { error: true }));
  writeReceiptQuietly(receiptPath, receipt);
  return receipt;
}

/**
 * Arm the hang watchdog. It is started before the first load so a protocol
 * handler that never responds still writes a failure receipt and exits 1;
 * runSmoke adopts the same controller and clears it on completion.
 */
function startSmokeWatchdog({ app, receiptPath, base }) {
  let done = false;
  const timer = setTimeout(() => {
    if (done) return;
    done = true;
    writeReceiptQuietly(receiptPath, buildSmokeReceipt(failureObservation(base, { timeout: true })));
    app.exit(1);
  }, SMOKE_TIMEOUT_MS);
  return {
    clear() {
      done = true;
      clearTimeout(timer);
    },
  };
}

/**
 * Run the hidden smoke against an already-loaded production window. Returns
 * `{ ok }`; every assertion passing is the only success. The watchdog owns the
 * hang path: it writes a failure receipt with a `timeout` assertion and exits 1
 * directly, so a promise that never resolves still produces evidence.
 */
async function runSmoke(options = {}) {
  const {
    app,
    win,
    intake,
    payloadRoot,
    identityPath,
    receiptPath,
    appVersion,
    profileMode,
    profileBase = null,
    stage = "boot",
    watchdog: providedWatchdog,
  } = options;
  // The packaged identity names the payload version. Comparing the manifest to
  // it catches a stale identity or a stale payload without hardcoding one
  // version, so the pinned archive and a local source payload share the check.
  const identity = readJson(identityPath);
  const base = {
    electron: process.versions?.electron ?? null,
    appVersion: appVersion ?? null,
    profileMode: profileMode ?? "override",
    stage,
    expectedModuleVersion: identity?.moduleVersion ?? null,
  };
  const watchdog = providedWatchdog ?? startSmokeWatchdog({ app, receiptPath, base });

  try {
    // The fixture lives under the smoke profile, never the real profile. The
    // page receives only its basename and bytes through the preload channel.
    const fixturePath = path.join(app.getPath("userData"), SMOKE_FIXTURE_NAME);
    fs.writeFileSync(fixturePath, syntheticNesImage());
    // Install the counters and the violation listener before the fixture so a
    // worklet module load and any boot-time violation are observed.
    const cspInstrumented = await instrumentPage(win);
    await intake.openPath(fixturePath);

    const playerReady = await pollDataset(win, "player", "ready", PLAYER_CEILING_MS);
    const workerReady = playerReady
      ? await pollDataset(win, "worker", "ready", WORKER_CEILING_MS)
      : false;
    const page = await evaluatePage(win);
    const instrumentation = await readInstrumentation(win);
    // Snapshot the player's own violations before the negative controls add
    // theirs, so csp-no-player-boot-violations measures the shipped boot only.
    const cspPlayerViolations = instrumentation.violations;
    const csp = await evaluateCspControls(win);

    // The expected paths are built from the literal frozen names, not the
    // imported constants, so a rename cannot pass. Only booleans cross into the
    // receipt; the base never does.
    const expectedUserData = profileBase
      ? path.join(path.resolve(profileBase), "LibFuturo Desktop")
      : null;
    const expectedSessionData = expectedUserData
      ? path.join(expectedUserData, "session")
      : null;
    const actualUserData = app.getPath("userData");
    const actualSessionData = app.getPath("sessionData");
    const userDataMatches = expectedUserData !== null && actualUserData === expectedUserData;
    const userDataBasename = path.basename(actualUserData) === "LibFuturo Desktop";
    const sessionDataMatches = expectedSessionData !== null && actualSessionData === expectedSessionData;
    const sessionDataBasename = path.basename(actualSessionData) === "session";

    let digestMatches = false;
    try {
      digestMatches =
        typeof identity?.manifestSha256 === "string" &&
        identity.manifestSha256 === sha256File(path.join(payloadRoot, "manifest.json"));
    } catch {
      digestMatches = false;
    }

    const observed = {
      ...base,
      packaged: app.isPackaged === true,
      origin: page.origin,
      userDataMatches,
      userDataBasename,
      sessionDataMatches,
      sessionDataBasename,
      secureContext: page.secureContext,
      wordmarkPresent: page.wordmarkPresent === true,
      wordmarkLoaded: page.wordmarkLoaded === true,
      audioWorklet: page.audioWorklet,
      locks: page.locks,
      workerReady,
      addModuleCount: instrumentation.addModuleCount,
      addModuleError: instrumentation.addModuleError,
      streamingWasm: page.streamingWasm,
      indexedDbPassed: page.indexedDbPassed,
      saveTextBusy: page.saveTextBusy,
      saveTextUnavailable: page.saveTextUnavailable,
      manifestStatus: page.manifestStatus,
      moduleVersion: page.moduleVersion,
      identityModuleVersion: identity?.moduleVersion ?? null,
      digestMatches,
      manifestFileCount: page.manifestFileCount,
      manifestFilesChecked: page.manifestFilesChecked,
      manifestFilesMismatched: page.manifestFilesMismatched,
      cspInstrumented,
      cspPageEvalThrew: csp.pageEvalThrew,
      cspBlobBlocked: csp.blobBlocked,
      cspFileRejected: csp.fileRejected,
      cspFileViolation: csp.fileViolation,
      cspWorkerHeader: csp.workerHeader,
      cspPlayerViolations,
      pathFree: true,
    };

    const candidate = buildSmokeReceipt(observed);
    if (!receiptTextIsPathFree(`${JSON.stringify(candidate, null, 2)}\n`)) {
      observed.pathFree = false;
    }
    const receipt = buildSmokeReceipt(observed);
    writeReceiptQuietly(receiptPath, receipt);

    watchdog.clear();
    return { ok: receipt.summary.fail === 0 };
  } catch {
    watchdog.clear();
    writeReceiptQuietly(receiptPath, buildSmokeReceipt(failureObservation(base, { error: true })));
    return { ok: false };
  }
}

module.exports = {
  SMOKE_TIMEOUT_MS,
  SMOKE_FIXTURE_NAME,
  EXPECTED_ORIGIN,
  MANIFEST_URL,
  PINNED_MODULE_VERSION,
  SMOKE_STAGES,
  syntheticNesImage,
  makeAssertion,
  summarize,
  buildSmokeReceipt,
  validateSmokeReceipt,
  writeReceiptAtomic,
  writeReceiptQuietly,
  receiptTextIsPathFree,
  writeRejectedStageReceipt,
  startSmokeWatchdog,
  runSmoke,
};
