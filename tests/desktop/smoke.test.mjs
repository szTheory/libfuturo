// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import {
  SMOKE_TIMEOUT_MS,
  buildSmokeReceipt,
  syntheticNesImage,
  validateSmokeReceipt,
} from "../../electron/smoke.cjs";
import { receiptIsPathFree, smokeArgs, installCommand } from "../../scripts/run-desktop-smoke.mjs";

function passingObservation(overrides = {}) {
  return {
    electron: "45.8.2",
    appVersion: "0.1.0",
    packaged: true,
    origin: "app://libfuturo",
    secureContext: true,
    audioWorklet: "function",
    locks: "object",
    workerReady: true,
    manifestStatus: 200,
    moduleVersion: "0.6.1",
    identityModuleVersion: "0.6.1",
    digestMatches: true,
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
  assert.equal(receipt.summary.pass, receipt.assertions.length);
  assert.ok(receipt.assertions.length >= 9);
  assert.equal(receipt.payloadRoot, "player");
  assert.equal(receipt.identity, "player-identity.json");
  assert.equal(receipt.profileMode, "override");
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

test("smokeArgs returns the smoke launch arguments in order", () => {
  assert.deepEqual(
    smokeArgs({ receipt: "/tmp/receipt.json", profile: "/tmp/profile" }),
    ["--smoke", "--smoke-receipt", "/tmp/receipt.json", "--smoke-profile", "/tmp/profile"],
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

test("installCommand defaults the darwin destination beside the native app", () => {
  const argv = installCommand({
    platform: "darwin",
    artifact: "/home/example/Desktop/LibFuturo Desktop.app",
    home: "/home/example",
  });
  const destination = argv[argv.length - 1];
  assert.ok(destination.endsWith("Applications/LibFuturo Desktop.app"));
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

test("installCommand returns an explicit destination as given", () => {
  const destination = "/home/example/Applications/LibFuturo Desktop (beta).app";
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
