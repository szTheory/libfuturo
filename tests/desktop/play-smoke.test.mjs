// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import {
  PLAY_ASSERTION_IDS,
  PLAY_STAGES,
  FIXTURE_NAMES,
  TITLE_NES,
  SAVE_SAVED,
  SAVE_RESTORED,
  fixturesForStage,
  fixtureCompileCommand,
  revisionFromReceipt,
  expectedRevisionForStage,
  buildPlayReceipt,
} from "../../electron/play-smoke.cjs";
import { validateSmokeReceipt } from "../../electron/smoke.cjs";
import {
  smokeArgs,
  playStagesFor,
  stageReceiptPath,
} from "../../scripts/run-desktop-smoke.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const PLAY_SMOKE = path.join(ROOT, "electron/play-smoke.cjs");

function playAObservation(overrides = {}) {
  return {
    stage: "play-a",
    electron: "45.8.2",
    appVersion: "0.1.0",
    packaged: true,
    fixturePresent: true,
    title: TITLE_NES,
    status: "Playing your NES game.",
    keyPath: "debugger",
    pictureChanged: true,
    fullscreenEntered: true,
    fullscreenExited: true,
    saveText: SAVE_SAVED,
    revision: "3f2b1c4a-0000-4000-8000-000000000000",
    secondWriterText: false,
    quitHeld: true,
    pathFree: true,
    ...overrides,
  };
}

function playBObservation(overrides = {}) {
  return {
    stage: "play-b",
    electron: "45.8.2",
    appVersion: "0.1.0",
    packaged: true,
    fixturePresent: true,
    saveText: SAVE_RESTORED,
    historyPresent: true,
    revisionPresent: true,
    revision: "3f2b1c4a-0000-4000-8000-000000000000",
    secondWriterText: false,
    quitHeld: true,
    pathFree: true,
    ...overrides,
  };
}

function statusOf(receipt, id) {
  return receipt.assertions.find(assertion => assertion.id === id)?.status;
}

test("the play stages are exactly play-a, play-b and play-version", () => {
  assert.deepEqual([...PLAY_STAGES], ["play-a", "play-b", "play-version"]);
});

test("a passing play-a observation yields the exact assertion set and validates", () => {
  const receipt = buildPlayReceipt(playAObservation());
  assert.equal(receipt.summary.fail, 0);
  assert.deepEqual(receipt.assertions.map(assertion => assertion.id), PLAY_ASSERTION_IDS["play-a"]);
  assert.equal(receipt.stage, "play-a");
  assert.equal(receipt.revision, "3f2b1c4a-0000-4000-8000-000000000000");
  assert.equal(receipt.keyPath, "debugger");
  assert.deepEqual(validateSmokeReceipt(receipt), { ok: true, errors: [] });
});

test("a passing play-b observation yields the exact assertion set and validates", () => {
  const receipt = buildPlayReceipt(playBObservation());
  assert.equal(receipt.summary.fail, 0);
  assert.deepEqual(receipt.assertions.map(assertion => assertion.id), PLAY_ASSERTION_IDS["play-b"]);
  assert.deepEqual(validateSmokeReceipt(receipt), { ok: true, errors: [] });
});

test("an unchanged picture fails picture-changed", () => {
  const receipt = buildPlayReceipt(playAObservation({ pictureChanged: false }));
  assert.equal(statusOf(receipt, "picture-changed"), "fail");
  assert.equal(validateSmokeReceipt(receipt).ok, false);
});

test("a missing key-delivery path fails key-delivered", () => {
  const receipt = buildPlayReceipt(playAObservation({ keyPath: null }));
  assert.equal(statusOf(receipt, "key-delivered"), "fail");
});

test("fullscreen enter or exit failures fail their assertions", () => {
  assert.equal(
    statusOf(buildPlayReceipt(playAObservation({ fullscreenEntered: false })), "fullscreen-enter"),
    "fail",
  );
  assert.equal(
    statusOf(buildPlayReceipt(playAObservation({ fullscreenExited: false })), "fullscreen-exit"),
    "fail",
  );
});

test("a play-a without a recorded revision fails history-revision", () => {
  const receipt = buildPlayReceipt(playAObservation({ revision: null }));
  assert.equal(statusOf(receipt, "history-revision"), "fail");
});

test("a quit that never engaged the close hold fails quit-held", () => {
  assert.equal(statusOf(buildPlayReceipt(playAObservation({ quitHeld: false })), "quit-held"), "fail");
  assert.equal(statusOf(buildPlayReceipt(playBObservation({ quitHeld: false })), "quit-held"), "fail");
});

test("a second save writer fails no-second-writer", () => {
  const receipt = buildPlayReceipt(
    playBObservation({ saveText: "Saves are off in this tab because another tab is playing this game.", secondWriterText: true }),
  );
  assert.equal(statusOf(receipt, "no-second-writer"), "fail");
});

test("play-b fails when the play-a revision is absent", () => {
  const receipt = buildPlayReceipt(playBObservation({ revisionPresent: false }));
  assert.equal(statusOf(receipt, "history-has-revision"), "fail");
});

test("play-b fails when the restored copy never appears", () => {
  const receipt = buildPlayReceipt(playBObservation({ saveText: "Saved" }));
  assert.equal(statusOf(receipt, "restored"), "fail");
});

test("the play receipt carries the cross-stage revision and stays path-free", () => {
  const text = `${JSON.stringify(buildPlayReceipt(playAObservation()), null, 2)}\n`;
  assert.equal(/\/Users\//.test(text), false);
  assert.equal(/file:/i.test(text), false);
});

test("revisionFromReceipt returns only a non-empty string revision", () => {
  assert.equal(revisionFromReceipt({ revision: "abc" }), "abc");
  assert.equal(revisionFromReceipt({ revision: "" }), null);
  assert.equal(revisionFromReceipt({}), null);
  assert.equal(revisionFromReceipt(null), null);
});

test("expectedRevisionForStage prefers the in-memory play-a revision", () => {
  assert.equal(
    expectedRevisionForStage({ stage: "play-b", playRevision: "from-memory" }),
    "from-memory",
  );
  assert.equal(expectedRevisionForStage({ stage: "play-a", playRevision: "ignored" }), null);
});

test("expectedRevisionForStage reads play-a.json from the receipt directory", () => {
  const readFile = name => {
    assert.equal(path.basename(name), "play-a.json");
    return JSON.stringify({ revision: "from-file" });
  };
  assert.equal(
    expectedRevisionForStage({ stage: "play-version", receiptDir: "/tmp/receipts", readFile }),
    "from-file",
  );
  assert.equal(
    expectedRevisionForStage({
      stage: "play-b",
      receiptDir: "/tmp/receipts",
      readFile: () => "not json",
    }),
    null,
  );
});

test("fixturesForStage opens input.nes then battery.nes for play-a only", () => {
  assert.deepEqual(fixturesForStage("play-a"), [FIXTURE_NAMES.input, FIXTURE_NAMES.battery]);
  assert.deepEqual(fixturesForStage("play-b"), [FIXTURE_NAMES.battery]);
  assert.deepEqual(fixturesForStage("play-version"), [FIXTURE_NAMES.battery]);
  assert.deepEqual(fixturesForStage("boot"), []);
});

test("the fixture compile command uses cc and make_fixtures.c with both include dirs", () => {
  const argv = fixtureCompileCommand({ rootDir: "/repo", output: "/tmp/make_fixtures" });
  assert.equal(argv[0], "cc");
  assert.ok(argv.includes("/repo/tests/web-module/make_fixtures.c"));
  assert.ok(argv.includes("/repo/tests/installed-consumer"));
  assert.ok(argv.includes("/repo/tests"));
  assert.equal(argv[argv.indexOf("-o") + 1], "/tmp/make_fixtures");
  assert.equal(argv.includes("-Werror"), true);
});

test("smokeArgs appends the expected revision only for a cross-receipt stage", () => {
  assert.deepEqual(
    smokeArgs({ receipt: "r", profile: "p", stage: "play-b", expectRevision: "uuid" }),
    [
      "--smoke",
      "--stage",
      "play-b",
      "--smoke-receipt",
      "r",
      "--smoke-profile",
      "p",
      "--smoke-expect-revision",
      "uuid",
    ],
  );
  assert.deepEqual(
    smokeArgs({ receipt: "r", profile: "p", stage: "boot" }),
    ["--smoke", "--stage", "boot", "--smoke-receipt", "r", "--smoke-profile", "p"],
  );
});

test("--play runs play-a then play-b unless a stage is explicit", () => {
  assert.deepEqual(playStagesFor({ play: true }), ["play-a", "play-b"]);
  assert.deepEqual(playStagesFor({ play: true, stage: "play-a", stageExplicit: true }), ["play-a"]);
  assert.deepEqual(playStagesFor({ play: false, stage: "boot" }), ["boot"]);
});

test("a multi-stage run writes one receipt per stage under --receipt-dir", () => {
  assert.equal(
    stageReceiptPath({ receiptDir: ".local/phase30", stage: "play-a", multi: true }),
    path.resolve(".local/phase30/play-a.json"),
  );
  assert.throws(
    () => stageReceiptPath({ receipt: "r", stage: "play-a", multi: true }),
    /--receipt-dir/,
  );
  assert.equal(
    stageReceiptPath({ receipt: ".local/phase30/play-a.json", stage: "play-a", multi: false }),
    path.resolve(".local/phase30/play-a.json"),
  );
});

test("the play stage quits through the production close hold", () => {
  const source = fs.readFileSync(PLAY_SMOKE, "utf8");
  assert.match(source, /win\.close\(\)/);
  assert.match(source, /holdState\.value === true/);
  assert.match(source, /holdState = \{ value: false \}/);
});
