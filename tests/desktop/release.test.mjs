// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import {
  LATEST_BROWSER_TAG,
  RELEASE_TITLE,
  REQUIRED_CLAIMS,
  TAG,
  VERSION,
  assertDigestMatch,
  assertNotes,
  notesProblems,
  parseNotesDigests,
  preflightPredicates,
  receiptDigest,
  renderNotes,
} from "../../scripts/desktop-release.mjs";

const DIGESTS = [
  { platform: "macos", name: "FuturoPlayer-0.1.0-arm64.dmg", sha256: "a".repeat(64) },
  { platform: "windows", name: "FuturoPlayer-0.1.0-x64.exe", sha256: "b".repeat(64) },
  { platform: "linux", name: "FuturoPlayer-0.1.0-amd64.deb", sha256: "c".repeat(64) },
];

const NOTES = renderNotes({
  version: VERSION,
  digests: DIGESTS,
  runId: "51092069386",
  headSha: "8146dcfa8010bb51f9b59e50c39817cdc2854e6c",
});

const RELEASE_SH = path.join(
  path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../.."),
  "scripts/release-desktop.sh",
);

test("the tag namespace is desktop-v*", () => {
  assert.match(TAG, /^desktop-v\d+\.\d+\.\d+$/);
  assert.equal(TAG, `desktop-v${VERSION}`);
  assert.equal(RELEASE_TITLE, `FuturoPlayer ${VERSION}`);
  assert.equal(VERSION, "0.5.0");
  assert.equal(LATEST_BROWSER_TAG, "v0.10.0");
});

test("the notes title and install step name FuturoPlayer", () => {
  assert.ok(NOTES.includes(`browser player ${LATEST_BROWSER_TAG}`));
  assert.match(NOTES, /^# FuturoPlayer \d+\.\d+\.\d+ \(pre-release\)/);
  assert.match(NOTES, /Drag \*\*FuturoPlayer\*\* to Applications/);
  assert.doesNotMatch(NOTES, /LibFuturo Desktop/);
});

test("every required claim is present in the rendered notes", () => {
  for (const claim of REQUIRED_CLAIMS) {
    assert.ok(claim.pattern.test(NOTES), `missing claim: ${claim.label}`);
  }
  assert.deepEqual(notesProblems(NOTES), { ok: true, missing: [], forbidden: [] });
  assert.equal(assertNotes(NOTES), true);
});

test("a missing required claim is refused", () => {
  for (const claim of REQUIRED_CLAIMS) {
    const withoutClaim = NOTES.replace(new RegExp(claim.pattern.source, "gi"), "");
    const problems = notesProblems(withoutClaim);
    assert.equal(problems.ok, false, `removing '${claim.label}' still passed`);
    assert.ok(problems.missing.includes(claim.label));
    assert.throws(() => assertNotes(withoutClaim), /not claim-complete/);
  }
});

test("each forbidden claim is rejected", () => {
  const forbidden = [
    ["The app is notarized by Apple.", /positive notarization/],
    ["Signed by the LibFuturo team.", /publisher-identity/],
    ["The app auto-updates itself.", /automatic-update/],
    ["Windows is play-qualified for NES.", /Windows or Linux play-qualified/],
    ["Linux is play-qualified too.", /Windows or Linux play-qualified/],
  ];
  for (const [addition, label] of forbidden) {
    const problems = notesProblems(`${NOTES}\n${addition}\n`);
    assert.equal(problems.ok, false, `'${addition}' was accepted`);
    assert.ok(
      problems.forbidden.some(entry => label.test(entry)),
      `'${addition}' produced ${JSON.stringify(problems.forbidden)}`,
    );
    assert.throws(() => assertNotes(`${NOTES}\n${addition}\n`), /forbidden/);
  }
});

test("the negative required phrasing does not trip a forbidden pattern", () => {
  // "not notarized" and "updates are manual" are the required negative claims.
  assert.match(NOTES, /not notarized/i);
  assert.match(NOTES, /updates are manual/i);
  assert.deepEqual(notesProblems(NOTES).forbidden, []);
});

test("the digests are substituted exactly", () => {
  for (const digest of DIGESTS) {
    assert.ok(NOTES.includes(digest.name), `missing ${digest.name}`);
    assert.ok(NOTES.includes(digest.sha256), `missing digest for ${digest.name}`);
  }
  assert.ok(NOTES.includes("51092069386"));
  assert.ok(NOTES.includes("8146dcfa8010bb51f9b59e50c39817cdc2854e6c"));
  assert.deepEqual(parseNotesDigests(NOTES), DIGESTS.map(({ name, sha256 }) => ({ name, sha256 })));
});

test("renderNotes refuses a digest without a name or SHA-256", () => {
  assert.throws(() => renderNotes({ version: VERSION, digests: [], runId: "1", headSha: "x" }), /at least one/);
  assert.throws(
    () => renderNotes({ version: VERSION, digests: [{ name: "a.dmg", sha256: "not-a-digest" }], runId: "1", headSha: "x" }),
    /SHA-256/,
  );
});

test("the receipt digest is read from each platform's own shape", () => {
  const mac = { artifactSha256: "d".repeat(64) };
  const win = { exe: { sha256: "e".repeat(64) } };
  const linux = { deb: { sha256: "f".repeat(64) } };
  assert.equal(receiptDigest(mac, "macos"), "d".repeat(64));
  assert.equal(receiptDigest(win, "windows"), "e".repeat(64));
  assert.equal(receiptDigest(linux, "linux"), "f".repeat(64));
  assert.throws(() => receiptDigest({}, "macos"), /no SHA-256/);
  assert.throws(() => receiptDigest(win, "linux"), /no SHA-256/);
  assert.throws(() => receiptDigest(mac, "beos"), /unknown platform/);
});

test("a receipt digest mismatch is refused", () => {
  const receipt = { artifactSha256: "d".repeat(64) };
  assert.equal(
    assertDigestMatch({ measured: "d".repeat(64), receipt, platform: "macos", name: "a.dmg" }),
    "d".repeat(64),
  );
  assert.throws(
    () => assertDigestMatch({ measured: "e".repeat(64), receipt, platform: "macos", name: "a.dmg" }),
    /does not match/,
  );
});

test("every preflight predicate passes when all four hold", () => {
  assert.deepEqual(
    preflightPredicates({ treeClean: true, headMatches: true, tagAbsent: true, latestIsBrowser: true }),
    [],
  );
});

test("a dirty tree, HEAD mismatch, existing tag or wrong latest each refuse", () => {
  const rows = [
    ["treeClean", { treeClean: false }, /tracked changes/],
    ["headMatches", { headMatches: false }, /HEAD differs/],
    ["tagAbsent", { tagAbsent: false }, /already exists/],
    ["latestIsBrowser", { latestIsBrowser: false }, /latest release is not v\d+\.\d+\.\d+/],
  ];
  for (const [, overrides, pattern] of rows) {
    const reasons = preflightPredicates({
      treeClean: true,
      headMatches: true,
      tagAbsent: true,
      latestIsBrowser: true,
      ...overrides,
    });
    assert.equal(reasons.length, 1, `${JSON.stringify(overrides)} produced ${JSON.stringify(reasons)}`);
    assert.match(reasons[0], pattern);
  }
});

test("the preflight is fail-closed on an unknown predicate", () => {
  // A caller that forgets to pass a predicate must refuse, not publish.
  const reasons = preflightPredicates({});
  assert.equal(reasons.length, 4);
});

test("release-desktop.sh pins the release-critical publish and verify commands", () => {
  const source = fs.readFileSync(RELEASE_SH, "utf8");
  assert.match(source, /--prerelease/);
  assert.match(source, /--latest=false/);
  assert.match(source, /--target "\$HEAD_SHA"/);
  assert.equal(
    (source.match(/assert_receipt_digest (?:macos|windows|linux) /g) ?? []).length,
    3,
    "one digest comparison per platform",
  );
  assert.match(source, /repos\/\$REPOSITORY\/releases\/latest/);
  // The post-upload verify reads the published body and re-checks the tag SHA.
  assert.match(source, /published-notes\.md/);
  assert.match(source, /repos\/\$REPOSITORY\/commits\/\$TAG/);
});
