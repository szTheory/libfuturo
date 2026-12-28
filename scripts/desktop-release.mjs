#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Pure logic for the desktop release: the claim list the notes must carry, the
// notes renderer, the receipt-digest reader, the preflight refusal predicates
// and the notes-digest parser. scripts/release-desktop.sh is the thin CLI
// wrapper; keeping the decisions here lets the unit test exercise every refusal
// without touching the network or publishing anything.
//
// The release is a pre-release under the desktop-v* namespace. It serves only
// the bytes from a green desktop.yml run at the published HEAD, re-hashed
// against each artifact's own receipt.

/** The published version and tag. The namespace must stay desktop-v*. */
export const VERSION = "0.3.0";
export const TAG = `desktop-v${VERSION}`;
export const RELEASE_TITLE = `FuturoPlayer ${VERSION}`;

/** The browser release that must stay Latest after the desktop pre-release. */
export const LATEST_BROWSER_TAG = "v0.8.0";

/** The repository the release belongs to. */
export const REPOSITORY = "szTheory/libfuturo";

/**
 * Every claim the notes must carry. Each row is a pattern over the rendered
 * text; the label is what a refusal names, so a missing claim is actionable.
 */
export const REQUIRED_CLAIMS = [
  { id: "ad-hoc-signed", label: "ad-hoc signed", pattern: /ad-hoc signed/i },
  { id: "not-notarized", label: "not notarized", pattern: /not notarized/i },
  { id: "sha256", label: "a SHA-256 per artifact", pattern: /SHA-256/i },
  {
    id: "macos-open-anyway",
    label: "the macOS System Settings -> Privacy & Security -> Open Anyway steps",
    pattern: /System Settings[\s\S]{0,120}Privacy & Security[\s\S]{0,120}Open Anyway/i,
  },
  { id: "windows-smartscreen", label: "the Windows SmartScreen steps", pattern: /SmartScreen/i },
  { id: "manual-updates", label: "that updates are manual", pattern: /updates are manual/i },
  { id: "macos-only-play", label: "that only macOS is play-qualified", pattern: /only macOS is play-qualified/i },
  { id: "not-app-store-sandboxed", label: "that the app is not App Store sandboxed", pattern: /not App Store sandboxed/i },
  {
    id: "launch-smoke-only",
    label: "that the Linux deb and Windows NSIS are launch-smoked only",
    pattern: /Linux deb and Windows NSIS are launch-smoked only/i,
  },
];

/**
 * Claims the notes must never carry. Each pattern targets a positive assertion,
 * so the required negative phrasing ("not notarized", "updates are manual")
 * cannot trip it.
 */
export const FORBIDDEN_CLAIMS = [
  {
    id: "notarization",
    label: "a positive notarization claim",
    pattern: /\b(?:is|are|has been|was) notarized\b|\bnotarized by Apple\b|\bApple notarized\b/i,
  },
  {
    id: "publisher-identity",
    label: "a publisher-identity claim",
    pattern: /\bDeveloper ID\b|\bverified publisher\b|\bsigned by\b/i,
  },
  {
    id: "auto-update",
    label: "an automatic-update claim",
    pattern: /\bauto-?updates?\b|\bautomatically updates\b|\bself-updat(?:e|es|ing)\b/i,
  },
  {
    id: "windows-linux-play-qualified",
    label: "a Windows or Linux play-qualified claim",
    pattern: /\b(?:Windows|Linux)\b[^.\n]{0,60}\bplay-qualified\b/i,
  },
];

/**
 * The digest a platform's own receipt records for its artifact. macOS records
 * artifactSha256 at the top level; Windows and Linux nest it under exe/deb.
 */
export function receiptDigest(receipt, platform) {
  const canonical = String(platform).toLowerCase();
  let digest;
  if (canonical === "macos") digest = receipt?.artifactSha256;
  else if (canonical === "windows") digest = receipt?.exe?.sha256;
  else if (canonical === "linux") digest = receipt?.deb?.sha256;
  else throw new Error(`unknown platform: ${platform}`);
  if (typeof digest !== "string" || !/^[0-9a-f]{64}$/.test(digest)) {
    throw new Error(`the ${canonical} receipt carries no SHA-256 digest`);
  }
  return digest;
}

/**
 * Compare a digest measured from downloaded bytes with the digest the artifact's
 * own receipt recorded. A mismatch is a refusal: the bytes are not the ones the
 * build attested.
 */
export function assertDigestMatch({ measured, receipt, platform, name }) {
  const expected = receiptDigest(receipt, platform);
  if (measured !== expected) {
    throw new Error(`${name}: the measured SHA-256 ${measured} does not match the ${platform} receipt ${expected}`);
  }
  return expected;
}

/**
 * The refusal reasons for the preflight predicates. An empty array means every
 * predicate passed; any entry is a reason to refuse publication.
 */
export function preflightPredicates({ treeClean, headMatches, tagAbsent, latestIsBrowser }) {
  const reasons = [];
  if (treeClean !== true) reasons.push("the public tree has tracked changes outside .planning/");
  if (headMatches !== true) reasons.push("HEAD differs from the green desktop.yml run's headSha");
  if (tagAbsent !== true) reasons.push(`${TAG} already exists as a tag or release`);
  if (latestIsBrowser !== true) reasons.push(`the repository's latest release is not ${LATEST_BROWSER_TAG}`);
  return reasons;
}

/** The digest table row for one published artifact. */
function digestRow(digest) {
  return `| \`${digest.name}\` | \`${digest.sha256}\` |`;
}

/**
 * Render the release notes. `digests` is a list of { platform, name, sha256 };
 * every value is substituted, so the notes quote only measured facts.
 */
export function renderNotes({ version, digests, runId, headSha }) {
  if (!Array.isArray(digests) || digests.length === 0) {
    throw new Error("renderNotes needs at least one measured digest");
  }
  for (const digest of digests) {
    if (typeof digest?.name !== "string" || !/^[0-9a-f]{64}$/.test(digest?.sha256 ?? "")) {
      throw new Error("renderNotes received a digest without a name or SHA-256");
    }
  }
  const rows = digests.map(digestRow).join("\n");
  return `# FuturoPlayer ${version} (pre-release)

FuturoPlayer bundles browser player ${LATEST_BROWSER_TAG} in Electron.

- Neo Geo Pocket Color games play with your own 65,536-byte Color BIOS. The app asks for it once and keeps a private copy on this computer; File > Choose Neo Geo Pocket Color BIOS replaces it. Games keep their saves, and a new game starts from your console settings. This system has no save states or rewind. No BIOS and no games are included.
- Fast-forward while you play, and rewind on systems with save states.
- Recent games can show a short gameplay preview recorded on this computer. Settings can turn it off or clear it.
- The interface is available in English, French and German.

The packaged player uses the browser Gamepad API. The experimental macOS
controller reader used in development is separate. Home, Capture, battery
and vibration depend on the input features your system exposes.

This is a pre-release on the \`desktop-v*\` stream, separate from
the browser \`v*\` releases. Only macOS is play-qualified.

Source: \`desktop.yml\` run ${runId} at commit \`${headSha}\`. These are the bytes
that run produced; each digest below was recomputed from the downloaded
artifact and matched its own build receipt before upload.

## What ran

- **macOS** — the packaged app was installed from this DMG and passed the
  packaged boot stage (frozen \`app://libfuturo\` origin, both frozen profile
  paths, secure context, AudioWorklet, Web Locks, module worker, streaming wasm,
  IndexedDB, manifest digests and CSP negative controls).
- **Linux deb and Windows NSIS are launch-smoked only.** Each was built and
  started once in CI. Only macOS is play-qualified.

## Downloads and SHA-256

| File | SHA-256 |
|------|---------|
${rows}

## Signing

The app is ad-hoc signed. It is not notarized. No publisher identity is
asserted, and macOS Gatekeeper does not trust it on first open.

## Install and first open (macOS)

1. Download the \`.dmg\` and open it.
2. Drag **FuturoPlayer** to Applications.
3. The first open is refused by Gatekeeper. Open **System Settings**, go to
   **Privacy & Security**, scroll to **Security**, and click **Open Anyway**,
   then confirm **Open**.

The Gatekeeper dialog wording is not quoted here because it varies by macOS
version.

## Install and first open (Windows)

The \`.exe\` is an unsigned NSIS installer. Windows SmartScreen may warn: choose
**More info**, then **Run anyway** when that button is offered. Smart App
Control may block the installer outright; if it does, this build cannot be
installed on that machine.

## Install (Linux)

The \`.deb\` installs the app and its AppArmor profile. It is not play-qualified
in this release.

## Updates

Updates are manual: download a newer \`desktop-v*\` release and install it over
this one. The app performs no automatic update check.

## Limits

- ad-hoc signed, not notarized
- only macOS is play-qualified
- updates are manual
- not App Store sandboxed
- saves live under a frozen profile path; a version change keeps them
`;
}

/**
 * The required and forbidden claim problems in a notes text. `ok` is true only
 * when every required claim is present and no forbidden claim is.
 */
export function notesProblems(text) {
  const body = typeof text === "string" ? text : "";
  const missing = REQUIRED_CLAIMS.filter(claim => !claim.pattern.test(body)).map(claim => claim.label);
  const forbidden = FORBIDDEN_CLAIMS.filter(claim => claim.pattern.test(body)).map(claim => claim.label);
  return { ok: missing.length === 0 && forbidden.length === 0, missing, forbidden };
}

/** Throw unless the notes carry every required claim and no forbidden claim. */
export function assertNotes(text) {
  const problems = notesProblems(text);
  if (!problems.ok) {
    const parts = [];
    if (problems.missing.length > 0) parts.push(`missing: ${problems.missing.join("; ")}`);
    if (problems.forbidden.length > 0) parts.push(`forbidden: ${problems.forbidden.join("; ")}`);
    throw new Error(`the release notes are not claim-complete (${parts.join(" | ")})`);
  }
  return true;
}

/**
 * Parse the digest table back out of the notes, so `--verify` re-hashes the
 * served assets against the text that was published rather than against a
 * remembered value.
 */
export function parseNotesDigests(text) {
  const digests = [];
  for (const line of String(text ?? "").split(/\r?\n/)) {
    const match = line.match(/^\|\s*`([^`]+)`\s*\|\s*`([0-9a-f]{64})`\s*\|$/);
    if (match) digests.push({ name: match[1], sha256: match[2] });
  }
  return digests;
}
