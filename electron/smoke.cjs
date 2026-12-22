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
const EXPECTED_MODULE_VERSION = "0.6.1";
const EXPECTED_ORIGIN = "app://libfuturo";
const MANIFEST_URL = "app://libfuturo/manifest.json";
// Every stage stays behind --smoke so --smoke-profile and the watchdog are
// inherited; a second argv contract would let them drift.
const SMOKE_STAGES = Object.freeze(["boot", "play-a", "play-b", "play-version"]);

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
    makeAssertion("secure-context", true, observed.secureContext === true),
    makeAssertion("audio-worklet", true, observed.audioWorklet === "function"),
    makeAssertion("web-locks", true, observed.locks === "object"),
    makeAssertion("worker-ready", true, observed.workerReady === true),
    makeAssertion(
      "manifest",
      { status: 200, moduleVersion: EXPECTED_MODULE_VERSION },
      {
        status: observed.manifestStatus ?? null,
        moduleVersion: observed.moduleVersion ?? null,
      },
    ),
    makeAssertion(
      "identity",
      { moduleVersion: EXPECTED_MODULE_VERSION, digestMatches: true },
      {
        moduleVersion: observed.identityModuleVersion ?? null,
        digestMatches: observed.digestMatches === true,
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

function receiptTextIsPathFree(text) {
  if (typeof text !== "string") return false;
  return !/\/Users\//.test(text) && !/C:\\+Users/i.test(text) && !/file:/i.test(text);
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

async function evaluatePage(win) {
  const script = `(async () => {
    let manifestStatus = null;
    let moduleVersion = null;
    try {
      const response = await fetch(${JSON.stringify(MANIFEST_URL)});
      manifestStatus = response.status;
      try {
        const body = await response.json();
        moduleVersion = body?.moduleVersion ?? null;
      } catch {}
    } catch {}
    return {
      origin: location.origin,
      secureContext: isSecureContext === true,
      audioWorklet: typeof AudioWorklet,
      locks: typeof navigator.locks,
      crossOriginIsolated: crossOriginIsolated === true,
      manifestStatus,
      moduleVersion,
    };
  })()`;
  try {
    return await win.webContents.executeJavaScript(script, true);
  } catch {
    return {
      origin: null,
      secureContext: false,
      audioWorklet: "undefined",
      locks: "undefined",
      crossOriginIsolated: false,
      manifestStatus: null,
      moduleVersion: null,
    };
  }
}

function failureObservation(base, extra) {
  return {
    ...base,
    packaged: false,
    origin: null,
    secureContext: false,
    audioWorklet: "undefined",
    locks: "undefined",
    workerReady: false,
    manifestStatus: null,
    moduleVersion: null,
    identityModuleVersion: null,
    digestMatches: false,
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
    stage = "boot",
    watchdog: providedWatchdog,
  } = options;
  const base = {
    electron: process.versions?.electron ?? null,
    appVersion: appVersion ?? null,
    profileMode: profileMode ?? "override",
    stage,
  };
  const watchdog = providedWatchdog ?? startSmokeWatchdog({ app, receiptPath, base });

  try {
    // The fixture lives under the smoke profile, never the real profile. The
    // page receives only its basename and bytes through the preload channel.
    const fixturePath = path.join(app.getPath("userData"), SMOKE_FIXTURE_NAME);
    fs.writeFileSync(fixturePath, syntheticNesImage());
    await intake.openPath(fixturePath);

    const playerReady = await pollDataset(win, "player", "ready", PLAYER_CEILING_MS);
    const workerReady = playerReady
      ? await pollDataset(win, "worker", "ready", WORKER_CEILING_MS)
      : false;
    const page = await evaluatePage(win);

    const identity = readJson(identityPath);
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
      secureContext: page.secureContext,
      audioWorklet: page.audioWorklet,
      locks: page.locks,
      workerReady,
      manifestStatus: page.manifestStatus,
      moduleVersion: page.moduleVersion,
      identityModuleVersion: identity?.moduleVersion ?? null,
      digestMatches,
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
  EXPECTED_MODULE_VERSION,
  EXPECTED_ORIGIN,
  MANIFEST_URL,
  SMOKE_STAGES,
  syntheticNesImage,
  makeAssertion,
  summarize,
  buildSmokeReceipt,
  validateSmokeReceipt,
  writeReceiptAtomic,
  receiptTextIsPathFree,
  writeRejectedStageReceipt,
  startSmokeWatchdog,
  runSmoke,
};
