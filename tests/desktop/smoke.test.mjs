// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import {
  SMOKE_TIMEOUT_MS,
  PINNED_MODULE_VERSION,
  buildSmokeReceipt,
  receiptTextIsPathFree,
  syntheticNesImage,
  validateSmokeReceipt,
} from "../../electron/smoke.cjs";
import {
  receiptIsPathFree,
  smokeArgs,
  installCommand,
  launchCommand,
  locateWindowsExecutable,
  resolveArtifact,
  exitFailure,
} from "../../scripts/run-desktop-smoke.mjs";

const SCRIPT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../scripts/run-desktop-smoke.mjs");
const SANDBOX_DISABLE = "--no-sandbox";
// The exact assertion set a passing smoke must produce, in order. Listing the
// ids explicitly catches a silently dropped or renamed check; comparing
// summary.pass to assertions.length cannot.
const EXPECTED_ASSERTION_IDS = [
  "packaged",
  "origin",
  "logo-loaded",
  "user-data",
  "session-data",
  "secure-context",
  "audio-worklet",
  "web-locks",
  "worker-ready",
  "add-module",
  "streaming-wasm",
  "indexeddb",
  "saves-enabled",
  "manifest",
  "identity",
  "manifest-files",
  "csp-page-eval",
  "csp-blob-worker",
  "csp-file-fetch",
  "csp-worker-header",
  "csp-no-player-boot-violations",
  "receipt-path-free",
];

function passingObservation(overrides = {}) {
  return {
    electron: "45.8.2",
    appVersion: "0.1.0",
    packaged: true,
    origin: "app://libfuturo",
    wordmarkPresent: true,
    wordmarkLoaded: true,
    userDataMatches: true,
    userDataBasename: true,
    sessionDataMatches: true,
    sessionDataBasename: true,
    secureContext: true,
    audioWorklet: "function",
    locks: "object",
    workerReady: true,
    addModuleCount: 1,
    addModuleError: null,
    streamingWasm: true,
    indexedDbPassed: true,
    saveTextBusy: false,
    saveTextUnavailable: false,
    manifestStatus: 200,
    expectedModuleVersion: PINNED_MODULE_VERSION,
    moduleVersion: PINNED_MODULE_VERSION,
    identityModuleVersion: PINNED_MODULE_VERSION,
    digestMatches: true,
    manifestFileCount: 18,
    manifestFilesChecked: 18,
    manifestFilesMismatched: 0,
    cspInstrumented: true,
    cspPageEvalThrew: true,
    cspBlobBlocked: true,
    cspFileRejected: true,
    cspFileViolation: true,
    cspWorkerHeader: true,
    cspPlayerViolations: 0,
    pathFree: true,
    ...overrides,
  };
}

test("the synthetic NES fixture is a well-formed one-bank iNES image", () => {
  const image = syntheticNesImage();
  assert.equal(image.length, 24592);
  assert.deepEqual([...image.subarray(0, 4)], [0x4e, 0x45, 0x53, 0x1a]);
  assert.equal(image[4], 1, "one PRG bank");
  assert.equal(image[5], 1, "one CHR bank");
});

test("a passing observation yields one passing assertion per fact", () => {
  const receipt = buildSmokeReceipt(passingObservation());
  assert.equal(receipt.summary.fail, 0);
  assert.deepEqual(receipt.assertions.map(assertion => assertion.id), EXPECTED_ASSERTION_IDS);
  for (const assertion of receipt.assertions) {
    assert.equal(assertion.status, "pass", assertion.id);
  }
  assert.equal(receipt.payloadRoot, "player");
  assert.equal(receipt.identity, "player-identity.json");
  assert.equal(receipt.profileMode, "override");
});

test("a payload without a brand image skips the logo assertion", () => {
  // The pinned payload predates the logo. The boot must still pass, and the
  // receipt must not claim a logo check it could not run.
  const receipt = buildSmokeReceipt(passingObservation({ wordmarkPresent: false, wordmarkLoaded: false }));
  assert.equal(receipt.summary.fail, 0);
  assert.equal(receipt.assertions.some(assertion => assertion.id === "logo-loaded"), false);
});

test("a page that ships a logo must load it", () => {
  const receipt = buildSmokeReceipt(passingObservation({ wordmarkLoaded: false }));
  const logo = receipt.assertions.find(assertion => assertion.id === "logo-loaded");
  assert.equal(logo.status, "fail");
});

test("the receipt profileMode reflects the resolved mode", () => {  assert.equal(buildSmokeReceipt(passingObservation()).profileMode, "override");
  assert.equal(
    buildSmokeReceipt(passingObservation({ profileMode: "default" })).profileMode,
    "default",
  );
});

test("the receipt stage reflects the requested stage", () => {
  assert.equal(buildSmokeReceipt(passingObservation()).stage, "boot");
  assert.equal(buildSmokeReceipt(passingObservation({ stage: "play-a" })).stage, "play-a");
});

test("a wrong userData or sessionData observation fails its assertion and stays path-free", () => {
  const userData = buildSmokeReceipt(passingObservation({ userDataMatches: false }));
  assert.equal(
    userData.assertions.find(assertion => assertion.id === "user-data").status,
    "fail",
  );
  const sessionData = buildSmokeReceipt(passingObservation({ sessionDataMatches: false }));
  assert.equal(
    sessionData.assertions.find(assertion => assertion.id === "session-data").status,
    "fail",
  );
  assert.equal(receiptTextIsPathFree(`${JSON.stringify(userData, null, 2)}\n`), true);
  assert.equal(receiptTextIsPathFree(`${JSON.stringify(sessionData, null, 2)}\n`), true);
});

test("a manifest digest or byte mismatch fails manifest-files", () => {
  const mismatch = buildSmokeReceipt(passingObservation({ manifestFilesMismatched: 1 }));
  assert.equal(
    mismatch.assertions.find(assertion => assertion.id === "manifest-files").status,
    "fail",
  );
  const empty = buildSmokeReceipt(
    passingObservation({ manifestFileCount: 0, manifestFilesChecked: 0 }),
  );
  assert.equal(
    empty.assertions.find(assertion => assertion.id === "manifest-files").status,
    "fail",
  );
});

test("a player boot CSP violation after instrumentation fails csp-no-player-boot-violations", () => {
  const receipt = buildSmokeReceipt(passingObservation({ cspPlayerViolations: 1 }));
  assert.equal(
    receipt.assertions.find(assertion => assertion.id === "csp-no-player-boot-violations").status,
    "fail",
  );
  const uninstrumented = buildSmokeReceipt(passingObservation({ cspInstrumented: false }));
  assert.equal(
    uninstrumented.assertions.find(assertion => assertion.id === "csp-no-player-boot-violations").status,
    "fail",
  );
});

test("saves-enabled fails when the page reports saves are off or unavailable", () => {
  const busy = buildSmokeReceipt(passingObservation({ saveTextBusy: true }));
  assert.equal(
    busy.assertions.find(assertion => assertion.id === "saves-enabled").status,
    "fail",
  );
  const unavailable = buildSmokeReceipt(passingObservation({ saveTextUnavailable: true }));
  assert.equal(
    unavailable.assertions.find(assertion => assertion.id === "saves-enabled").status,
    "fail",
  );
  const noIndexedDb = buildSmokeReceipt(passingObservation({ indexedDbPassed: false }));
  assert.equal(
    noIndexedDb.assertions.find(assertion => assertion.id === "saves-enabled").status,
    "fail",
  );
});

test("a valid receipt validates", () => {
  const result = validateSmokeReceipt(buildSmokeReceipt(passingObservation()));
  assert.deepEqual(result, { ok: true, errors: [] });
});

test("validateSmokeReceipt rejects a missing schemaVersion", () => {
  const receipt = buildSmokeReceipt(passingObservation());
  delete receipt.schemaVersion;
  assert.equal(validateSmokeReceipt(receipt).ok, false);
});

test("validateSmokeReceipt rejects a fail assertion", () => {
  const receipt = buildSmokeReceipt(passingObservation({ packaged: false }));
  const result = validateSmokeReceipt(receipt);
  assert.equal(result.ok, false);
  assert.ok(result.errors.some(error => error.includes("failing")));
});

test("validateSmokeReceipt rejects a summary mismatch", () => {
  const receipt = buildSmokeReceipt(passingObservation());
  receipt.summary.pass += 1;
  const result = validateSmokeReceipt(receipt);
  assert.equal(result.ok, false);
  assert.ok(result.errors.some(error => error.includes("summary.pass")));
});

test("smokeArgs returns the staged smoke launch arguments in order", () => {
  assert.deepEqual(
    smokeArgs({ receipt: "/tmp/receipt.json", profile: "/tmp/profile" }),
    [
      "--smoke",
      "--stage",
      "boot",
      "--smoke-receipt",
      "/tmp/receipt.json",
      "--smoke-profile",
      "/tmp/profile",
    ],
  );
  assert.deepEqual(
    smokeArgs({ receipt: "r", profile: "p", stage: "play-a" }),
    ["--smoke", "--stage", "play-a", "--smoke-receipt", "r", "--smoke-profile", "p"],
  );
});

test("receiptIsPathFree rejects home paths and file: URLs, accepts relative names", () => {
  assert.equal(receiptIsPathFree('{"payloadRoot":"player"}'), true);
  assert.equal(receiptIsPathFree('{"a":"/Users/example/x"}'), false);
  assert.equal(receiptIsPathFree('{"a":"C:\\\\Users\\\\example"}'), false);
  assert.equal(receiptIsPathFree('{"a":"file:///x"}'), false);
});

test("the smoke watchdog is 60 seconds", () => {
  assert.equal(SMOKE_TIMEOUT_MS, 60000);
});

test("the smoke watchdog is armed before the first load", () => {
  const source = fs.readFileSync(path.join(path.dirname(SCRIPT), "../electron/main.cjs"), "utf8");
  const smokeArmed = source.indexOf("startSmokeWatchdog({");
  const playArmed = source.indexOf("startPlayWatchdog({");
  const load = source.indexOf("await win.loadURL(INDEX_URL)");
  assert.ok(smokeArmed !== -1, "main arms the boot watchdog");
  assert.ok(playArmed !== -1, "main arms the play watchdog");
  assert.ok(load > smokeArmed && load > playArmed, "the watchdogs are armed before loadURL");
});

test("a non-zero app exit fails even when the receipt passes", () => {
  assert.equal(exitFailure({ timedOut: false, code: 0, signal: null }), null);
  assert.match(exitFailure({ timedOut: false, code: 1, signal: null }), /exited with code 1/);
  assert.match(exitFailure({ timedOut: true, code: null, signal: "SIGKILL" }), /did not exit/);
  assert.match(
    exitFailure({ timedOut: false, code: null, signal: "SIGTERM" }),
    /exited with code SIGTERM/,
  );
});

test("the runner owns its temp profile and sweeps the process group on timeout", () => {
  const source = fs.readFileSync(SCRIPT, "utf8");
  assert.match(source, /process\.on\("exit"/);
  assert.match(source, /process\.kill\(-child\.pid/);
  assert.match(source, /detached: process\.platform !== "win32"/);
});

test("installCommand defaults the darwin destination beside the native app", () => {
  const argv = installCommand({
    platform: "darwin",
    artifact: "/home/example/Desktop/FuturoPlayer.app",
    home: "/home/example",
  });
  const destination = argv[argv.length - 1];
  assert.ok(destination.endsWith("Applications/FuturoPlayer.app"));
  assert.equal(argv[1], "--app");
});

test("installCommand refuses the native player's path", () => {
  assert.throws(() =>
    installCommand({
      platform: "darwin",
      artifact: "/home/example/Desktop/x.dmg",
      home: "/home/example",
      destination: "/home/example/Applications/LibFuturo.app",
    }),
  );
});

test("installCommand refuses to install the app over itself", () => {
  assert.throws(
    () =>
      installCommand({
        platform: "darwin",
        artifact: "/home/example/Applications/FuturoPlayer.app",
        home: "/home/example",
      }),
    /over itself/,
  );
  assert.throws(
    () =>
      installCommand({
        platform: "darwin",
        artifact: "/home/example/Applications/FuturoPlayer.app",
        home: "/home/example",
        destination: "/home/example/Applications/FuturoPlayer.app",
      }),
    /over itself/,
  );
});

test("installCommand returns an explicit destination as given", () => {
  const destination = "/home/example/Applications/FuturoPlayer (beta).app";
  const argv = installCommand({
    platform: "darwin",
    artifact: "/home/example/Desktop/x.dmg",
    home: "/home/example",
    destination,
  });
  assert.equal(argv[argv.length - 1], destination);
});

test("dmg and app sources produce different first arguments", () => {
  const dmg = installCommand({ platform: "darwin", artifact: "/home/example/x.dmg", home: "/home/example" });
  const app = installCommand({ platform: "darwin", artifact: "/home/example/x.app", home: "/home/example" });
  assert.notEqual(dmg[1], app[1]);
  assert.equal(dmg[1], "--dmg");
  assert.equal(app[1], "--app");
});

test("validateSmokeReceipt rejects a null receipt", () => {
  assert.equal(validateSmokeReceipt(null).ok, false);
});

test("validateSmokeReceipt rejects an empty assertions array", () => {
  const receipt = buildSmokeReceipt(passingObservation());
  receipt.assertions = [];
  receipt.summary = { pass: 0, fail: 0 };
  assert.equal(validateSmokeReceipt(receipt).ok, false);
});

test("a passing receipt is path-free text", () => {
  const text = `${JSON.stringify(buildSmokeReceipt(passingObservation()), null, 2)}\n`;
  assert.equal(receiptIsPathFree(text), true);
});

test("receiptIsPathFree rejects a file: URL", () => {
  assert.equal(receiptIsPathFree('{"a":"file:///tmp/x"}'), false);
});

test("the Linux install uses --no-install-recommends", () => {
  const argv = installCommand({ platform: "linux", artifact: "/tmp/x.deb" });
  assert.equal(argv[0], "sudo");
  assert.equal(argv[1], "apt-get");
  assert.equal(argv.includes("--no-install-recommends"), true);
  assert.equal(argv[argv.length - 1], "/tmp/x.deb");
});

test("a relative Linux deb is prefixed with ./ so apt reads a local file", () => {
  const argv = installCommand({ platform: "linux", artifact: "desktop-dist/x.deb" });
  assert.equal(argv[argv.length - 1], "./desktop-dist/x.deb");
  const already = installCommand({ platform: "linux", artifact: "./desktop-dist/x.deb" });
  assert.equal(already[already.length - 1], "./desktop-dist/x.deb");
});

test("the Linux launch begins with xvfb-run -a", () => {
  const argv = launchCommand({
    platform: "linux",
    binary: "/opt/FuturoPlayer/futuroplayer",
    receipt: "/tmp/receipt.json",
    profile: "/tmp/profile",
  });
  assert.equal(argv[0], "xvfb-run");
  assert.equal(argv[1], "-a");
  assert.equal(argv[2], "/opt/FuturoPlayer/futuroplayer");
  assert.deepEqual(argv.slice(3), smokeArgs({ receipt: "/tmp/receipt.json", profile: "/tmp/profile" }));
});

test("no install or launch command contains the sandbox-disable switch", () => {
  const commands = [
    installCommand({ platform: "linux", artifact: "/tmp/x.deb" }),
    installCommand({ platform: "windows", artifact: "C:\\x.exe" }),
    installCommand({ platform: "macos", artifact: "/tmp/x.dmg", home: "/home/example" }),
    launchCommand({ platform: "linux", binary: "/opt/x", receipt: "/tmp/r", profile: "/tmp/p" }),
    launchCommand({ platform: "windows", binary: "C:\\x.exe", receipt: "r", profile: "p" }),
    launchCommand({ platform: "macos", binary: "/x", receipt: "r", profile: "p" }),
  ];
  for (const argv of commands) assert.equal(argv.includes(SANDBOX_DISABLE), false, argv.join(" "));
});

test("locateWindowsExecutable finds the exe under Programs", () => {
  const localAppData = path.join("/fake", "LocalAppData");
  const root = path.join(localAppData, "Programs");
  const installDir = path.join(root, "libfuturo-desktop");
  const layout = new Map([
    [root, ["libfuturo-desktop"]],
    [installDir, ["FuturoPlayer.exe"]],
  ]);
  const readdir = dir => {
    if (layout.has(dir)) return layout.get(dir);
    throw new Error("ENOENT");
  };
  const exists = candidate => layout.has(candidate);
  const found = locateWindowsExecutable({ localAppData, exists, readdir });
  assert.equal(found, path.join(installDir, "FuturoPlayer.exe"));
});

test("locateWindowsExecutable throws when Programs holds no exe", () => {
  const localAppData = path.join("/fake", "LocalAppData");
  const root = path.join(localAppData, "Programs");
  assert.throws(
    () =>
      locateWindowsExecutable({
        localAppData,
        exists: candidate => candidate === root,
        readdir: () => [],
      }),
    /not found under/,
  );
});

test("resolveArtifact returns a concrete path unchanged", () => {
  assert.equal(resolveArtifact({ artifact: "/tmp/x.dmg", exists: () => true }), "/tmp/x.dmg");
});

test("resolveArtifact resolves a one-match glob", () => {
  const resolved = resolveArtifact({
    artifact: "dist/*.deb",
    dir: "dist",
    readdir: () => ["a.deb", "b.dmg"],
    exists: () => false,
  });
  assert.equal(resolved, path.join("dist", "a.deb"));
});

test("resolveArtifact throws on zero glob matches", () => {
  assert.throws(
    () =>
      resolveArtifact({
        artifact: "dist/*.deb",
        dir: "dist",
        readdir: () => ["b.dmg"],
        exists: () => false,
      }),
    /expected exactly one/,
  );
});

test("resolveArtifact throws on two glob matches", () => {
  assert.throws(
    () =>
      resolveArtifact({
        artifact: "dist/*.deb",
        dir: "dist",
        readdir: () => ["a.deb", "b.deb"],
        exists: () => false,
      }),
    /expected exactly one/,
  );
});

test("resolveArtifact discovers the single platform artifact by extension", () => {
  const resolved = resolveArtifact({
    platform: "linux",
    dir: "dist",
    readdir: () => ["a.deb", "b.exe"],
    exists: () => false,
  });
  assert.equal(resolved, path.join("dist", "a.deb"));
});

test("the runner rejects a flag as the value of a value-taking flag", () => {
  const result = spawnSync(process.execPath, [SCRIPT, "--app", "--receipt", "x"], {
    encoding: "utf8",
  });
  assert.equal(result.status, 2);
  assert.match(result.stderr, /--app needs a value/);
});

test("--print-plan emits JSON with install and launch arrays", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "lf-plan-"));
  try {
    fs.writeFileSync(path.join(dir, "FuturoPlayer-0.1.0-amd64.deb"), "");
    const result = spawnSync(
      process.execPath,
      [
        SCRIPT,
        "--platform",
        "linux",
        "--artifact",
        path.join(dir, "*.deb"),
        "--artifact-dir",
        dir,
        "--print-plan",
      ],
      { encoding: "utf8" },
    );
    assert.equal(result.status, 0, result.stderr);
    const plan = JSON.parse(result.stdout);
    assert.ok(Array.isArray(plan.install));
    assert.ok(Array.isArray(plan.launch));
    assert.equal(plan.install.includes("--no-install-recommends"), true);
    assert.equal(plan.launch[0], "xvfb-run");
    assert.equal(plan.install.includes(SANDBOX_DISABLE), false);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
