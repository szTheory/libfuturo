#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Publish the qualified desktop bytes as the desktop-v0.1.0 pre-release.
#
# The published bytes must come from a green desktop.yml run at HEAD, never from
# a stale run or a local build. The preflight refuses a dirty public tree, a HEAD
# with no green run, an existing tag or release, or a latest release that is not
# the browser v0.7.2; it then downloads that run's artifacts, recomputes each
# SHA-256 from the bytes and compares it with the digest inside the artifact's
# own receipt before writing the notes.
#
#   scripts/release-desktop.sh --preflight
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
cd "$ROOT_DIR"

# One version source: the release module the notes, title and tag all read.
VERSION="$(node -e 'process.stdout.write(require("./scripts/desktop-release.mjs").VERSION)')"
readonly VERSION
readonly TAG="desktop-v${VERSION}"
readonly REPOSITORY="szTheory/libfuturo"
readonly LATEST_BROWSER_TAG="v0.7.2"
readonly WORKFLOW="desktop.yml"
readonly RELEASE_ROOT="$ROOT_DIR/.local/desktop-release"
readonly NOTES="$RELEASE_ROOT/notes.md"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
note() { printf '%s\n' "$1"; }

usage() {
  printf '%s\n' 'usage: release-desktop.sh --preflight | --publish | --verify' >&2
}

# Resolve exactly one file matching a pattern anywhere under a directory. Zero
# or several matches is a refusal: a stale or duplicate artifact must never be
# published in place of the one this run produced.
one_file() {
  local root="$1" pattern="$2" label="$3"
  local matches=()
  local line
  while IFS= read -r line; do
    matches+=("$line")
  done < <(find "$root" -type f -name "$pattern" -print)
  if [[ ${#matches[@]} -ne 1 ]]; then
    die "expected exactly one ${label} under ${root#"$ROOT_DIR"/}, found ${#matches[@]}"
  fi
  printf '%s\n' "${matches[0]}"
}

# The newest completed, successful desktop.yml run whose headSha is exactly the
# given commit. Empty output means no green final-HEAD run exists; the caller
# refuses rather than falling back to an older run.
find_green_run() {
  local head="$1"
  gh run list --workflow="$WORKFLOW" --limit 100 \
    --json databaseId,headSha,conclusion,status \
    | node -e '
const fs = require("node:fs");
const head = process.argv[1];
let runs = [];
try {
  runs = JSON.parse(fs.readFileSync(0, "utf8"));
} catch {
  process.exit(0);
}
const run = runs.find(entry => entry.headSha === head && entry.status === "completed" && entry.conclusion === "success");
process.stdout.write(run ? String(run.databaseId) : "");
' "$head"
}

# Compare a measured digest with the digest the artifact's own receipt recorded.
assert_receipt_digest() {
  local platform="$1" measured="$2" receipt_path="$3" name="$4"
  node -e '
const fs = require("node:fs");
const release = require("./scripts/desktop-release.mjs");
const [platform, measured, receiptPath, name] = process.argv.slice(1);
const receipt = JSON.parse(fs.readFileSync(receiptPath, "utf8"));
release.assertDigestMatch({ measured, receipt, platform, name });
' "$platform" "$measured" "$receipt_path" "$name"
}

run_preflight() {
  HEAD_SHA="$(git rev-parse HEAD)"

  local tree_clean=false tag_absent=false latest_is_browser=false
  if [[ -z "$(git status --porcelain --untracked-files=no -- . ':(exclude).planning')" ]]; then
    tree_clean=true
  fi

  # The tag and the release are separate namespaces: either one existing means
  # a re-run must refuse instead of silently overwriting published bytes.
  if ! gh release view "$TAG" >/dev/null 2>&1; then
    if ! gh api "repos/$REPOSITORY/git/ref/tags/$TAG" >/dev/null 2>&1; then
      tag_absent=true
    fi
  fi

  local latest
  latest="$(gh api "repos/$REPOSITORY/releases/latest" --jq .tag_name 2>/dev/null || true)"
  if [[ "$latest" == "$LATEST_BROWSER_TAG" ]]; then
    latest_is_browser=true
  fi

  RUN_ID="$(find_green_run "$HEAD_SHA")"
  if [[ -z "$RUN_ID" ]]; then
    die "no green $WORKFLOW run at HEAD $HEAD_SHA; push a temporary branch at HEAD, dispatch the matrix, and retry"
  fi

  node -e '
const release = require("./scripts/desktop-release.mjs");
const [treeClean, tagAbsent, latestIsBrowser] = process.argv.slice(1).map(value => value === "true");
const reasons = release.preflightPredicates({
  treeClean,
  headMatches: true,
  tagAbsent,
  latestIsBrowser,
});
if (reasons.length > 0) {
  for (const reason of reasons) process.stderr.write(`refuse: ${reason}\n`);
  process.exit(1);
}
' "$tree_clean" "$tag_absent" "$latest_is_browser" || die "preflight refused"

  DL_DIR="$RELEASE_ROOT/$RUN_ID"
  rm -rf "$DL_DIR"
  mkdir -p "$DL_DIR"
  gh run download "$RUN_ID" -D "$DL_DIR" >/dev/null

  DMG="$(one_file "$DL_DIR" '*.dmg' 'macOS DMG')"
  EXE="$(one_file "$DL_DIR" '*.exe' 'Windows installer')"
  DEB="$(one_file "$DL_DIR" '*.deb' 'Linux deb')"
  local mac_receipt win_receipt linux_receipt
  mac_receipt="$(one_file "$DL_DIR" 'package-receipt.json' 'macOS build receipt')"
  win_receipt="$(one_file "$DL_DIR" 'package-win.json' 'Windows build receipt')"
  linux_receipt="$(one_file "$DL_DIR" 'package-linux.json' 'Linux build receipt')"

  DMG_SHA="$(node scripts/desktop-archive.mjs sha256 "$DMG")"
  EXE_SHA="$(node scripts/desktop-archive.mjs sha256 "$EXE")"
  DEB_SHA="$(node scripts/desktop-archive.mjs sha256 "$DEB")"

  assert_receipt_digest macos "$DMG_SHA" "$mac_receipt" "$(basename "$DMG")" \
    || die "the macOS digest does not match its own receipt"
  assert_receipt_digest windows "$EXE_SHA" "$win_receipt" "$(basename "$EXE")" \
    || die "the Windows digest does not match its own receipt"
  assert_receipt_digest linux "$DEB_SHA" "$linux_receipt" "$(basename "$DEB")" \
    || die "the Linux digest does not match its own receipt"

  mkdir -p "$RELEASE_ROOT"
  node -e '
const fs = require("node:fs");
const release = require("./scripts/desktop-release.mjs");
const [out, version, runId, headSha, ...rest] = process.argv.slice(1);
const digests = [];
for (let index = 0; index < rest.length; index += 3) {
  digests.push({ platform: rest[index], name: rest[index + 1], sha256: rest[index + 2] });
}
const text = release.renderNotes({ version, digests, runId, headSha });
release.assertNotes(text);
fs.writeFileSync(out, text.endsWith("\n") ? text : `${text}\n`);
' "$NOTES" "$VERSION" "$RUN_ID" "$HEAD_SHA" \
    macos "$(basename "$DMG")" "$DMG_SHA" \
    windows "$(basename "$EXE")" "$EXE_SHA" \
    linux "$(basename "$DEB")" "$DEB_SHA" \
    || die "the release notes are not claim-complete"

  note "ok preflight run $RUN_ID head $HEAD_SHA"
  printf 'sha256 macos   %s  %s\n' "$DMG_SHA" "$(basename "$DMG")"
  printf 'sha256 windows %s  %s\n' "$EXE_SHA" "$(basename "$EXE")"
  printf 'sha256 linux   %s  %s\n' "$DEB_SHA" "$(basename "$DEB")"
  note "notes .local/desktop-release/notes.md"
}

# Publish the three downloaded artifacts as the desktop-v* pre-release. The
# preflight runs again here, so a re-run refuses on the existing tag instead of
# overwriting published bytes, and the target is the exact run's headSha.
cmd_publish() {
  run_preflight
  local title
  title="$(node -e 'process.stdout.write(require("./scripts/desktop-release.mjs").RELEASE_TITLE)')"
  gh release create "$TAG" \
    --prerelease --latest=false \
    --target "$HEAD_SHA" \
    --title "$title" \
    --notes-file "$NOTES" \
    "$DMG" "$EXE" "$DEB"
  note "ok publish $TAG"
  # Self-verify against the published body so the post-upload integrity check
  # cannot be skipped by forgetting a separate --verify invocation (WR-02).
  cmd_verify
}

# Verify the release identity and re-hash the served bytes against the digests
# the notes published. isLatest is not a gh release-view field, so the API's
# releases/latest is the authoritative check that the browser v0.7.2 stays
# Latest and this pre-release does not take it.
cmd_verify() {
  local view tag_name prerelease latest_tag view_prerelease
  view="$(gh api "repos/$REPOSITORY/releases/tags/$TAG" 2>/dev/null)" \
    || die "the release $TAG does not exist"
  tag_name="$(node -e '
const fs = require("node:fs");
process.stdout.write(String(JSON.parse(fs.readFileSync(0, "utf8")).tag_name ?? ""));
' <<<"$view")"
  prerelease="$(node -e '
const fs = require("node:fs");
process.stdout.write(String(JSON.parse(fs.readFileSync(0, "utf8")).prerelease ?? ""));
' <<<"$view")"
  [[ "$tag_name" == "$TAG" ]] || die "the release tag is '$tag_name', expected $TAG"
  [[ "$prerelease" == "true" ]] || die "$TAG is not a pre-release"
  view_prerelease="$(gh release view "$TAG" --json isPrerelease --jq .isPrerelease)"
  [[ "$view_prerelease" == "true" ]] || die "gh release view does not report $TAG as a pre-release"

  latest_tag="$(gh api "repos/$REPOSITORY/releases/latest" --jq .tag_name)"
  [[ "$latest_tag" == "$LATEST_BROWSER_TAG" ]] \
    || die "the latest release is $latest_tag, expected $LATEST_BROWSER_TAG"
  [[ "$tag_name" != "$latest_tag" ]] || die "$TAG is marked Latest"

  # Re-hash against the *published* body, not the local notes file: if the body
  # was edited on GitHub after upload, the check must follow the served text.
  # The release must also be a real (non-draft) release (WR-02).
  local body_file="$RELEASE_ROOT/published-notes.md"
  mkdir -p "$RELEASE_ROOT"
  node -e '
const fs = require("node:fs");
const view = JSON.parse(fs.readFileSync(0, "utf8"));
if (view.draft !== false) {
  console.error("the release is still a draft");
  process.exit(1);
}
const body = String(view.body ?? "");
if (body.length === 0) {
  console.error("the published release body is empty");
  process.exit(1);
}
fs.writeFileSync(process.argv[1], body.endsWith("\n") ? body : `${body}\n`);
' "$body_file" <<<"$view" || die "the published release body is missing or still a draft"

  # The tag must still resolve to the commit the notes quote, so a moved tag
  # cannot pass the post-upload provenance check (WR-03).
  local notes_head tag_sha
  notes_head="$(node -e '
const fs = require("node:fs");
const text = fs.readFileSync(process.argv[1], "utf8");
const match = text.match(/at commit `([0-9a-f]{40})`/);
if (!match) {
  console.error("the notes quote no head SHA");
  process.exit(1);
}
process.stdout.write(match[1]);
' "$body_file")" || die "the published notes quote no head SHA"
  tag_sha="$(gh api "repos/$REPOSITORY/commits/$TAG" --jq .sha)"
  [[ "$tag_sha" == "$notes_head" ]] \
    || die "the tag resolves to $tag_sha, but the notes quote $notes_head"

  PUBLISHED_DIR="$RELEASE_ROOT/published"
  rm -rf "$PUBLISHED_DIR"
  mkdir -p "$PUBLISHED_DIR"
  gh release download "$TAG" -D "$PUBLISHED_DIR" >/dev/null

  node -e '
const fs = require("node:fs");
const path = require("node:path");
const release = require("./scripts/desktop-release.mjs");
const { sha256File } = require("./scripts/desktop-archive.mjs");
const [notesPath, dir] = process.argv.slice(1);
const digests = release.parseNotesDigests(fs.readFileSync(notesPath, "utf8"));
if (digests.length === 0) {
  console.error("the notes quote no digests");
  process.exit(1);
}
for (const digest of digests) {
  const file = path.join(dir, digest.name);
  if (!fs.existsSync(file)) {
    console.error(`published asset missing: ${digest.name}`);
    process.exit(1);
  }
  const measured = sha256File(file);
  if (measured !== digest.sha256) {
    console.error(`${digest.name}: the published bytes are ${measured}, the notes say ${digest.sha256}`);
    process.exit(1);
  }
  process.stdout.write(`ok published ${digest.name} ${measured}\n`);
}
' "$body_file" "$PUBLISHED_DIR" || die "a published asset does not match the published notes"

  note "ok verify $TAG is a pre-release and $LATEST_BROWSER_TAG is still latest"
}

main() {
  case "${1:-}" in
    --preflight) run_preflight ;;
    --publish) cmd_publish ;;
    --verify) cmd_verify ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"
