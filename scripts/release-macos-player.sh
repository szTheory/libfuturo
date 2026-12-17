#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BUILD_ROOT="$ROOT_DIR/build"
ARTIFACTS="$BUILD_ROOT/macos-player-artifacts"
STAGING_PARENT="$BUILD_ROOT/macos-player-staging"
LOCAL_EVIDENCE="$ARTIFACTS/release-evidence.json"
FINAL_EVIDENCE="$ARTIFACTS/final-release-evidence.json"
FINAL_ARCHIVE="$ARTIFACTS/LibFuturo-0.4.0.zip"
MAPPING="$ROOT_DIR/.local/macos-player/release-source-mapping.json"
EVIDENCE_TOOL="$ROOT_DIR/scripts/record-macos-player-release-evidence.py"
SOURCE_GATE="$ROOT_DIR/scripts/check-macos-player-source-gate.sh"
ARCHIVE_CHECKER="$ROOT_DIR/tests/installed-macos-host/check-product-archive.py"
SUPERVISOR="$BUILD_ROOT/macos-player/product_app_supervisor"
PRODUCT_APP="$BUILD_ROOT/macos-player-product-only/libfuturo_player.app"
RELEASE_VERSION="0.4.0"
RELEASE_TAG="v$RELEASE_VERSION"
WORK_DIR=""
DOWNLOAD_DIR=""
INSTALL_TEMP=""
BACKUP=""
INSTALLED_NEW=false

cleanup() {
  local status=$?
  trap - EXIT HUP INT TERM
  if [[ $status -ne 0 && -n "$BACKUP" && -e "$BACKUP" ]]; then
    [[ ! -e "${HOME:-}/Applications/LibFuturo.app" ]] || /bin/rm -rf -- "${HOME}/Applications/LibFuturo.app"
    /bin/mv "$BACKUP" "${HOME}/Applications/LibFuturo.app" || status=1
  elif [[ $status -ne 0 && "$INSTALLED_NEW" = true ]]; then
    /bin/rm -rf -- "${HOME:-}/Applications/LibFuturo.app"
  elif [[ $status -eq 0 && -n "$BACKUP" && -e "$BACKUP" ]]; then
    /bin/rm -rf -- "$BACKUP"
  fi
  if [[ -n "$INSTALL_TEMP" && -e "$INSTALL_TEMP" ]]; then /bin/rm -rf -- "$INSTALL_TEMP"; fi
  for path in "$WORK_DIR" "$DOWNLOAD_DIR"; do
    if [[ -n "$path" && -d "$path" ]]; then
      case "$path/" in "$STAGING_PARENT"/*) /bin/rm -rf -- "$path" ;; *) status=1 ;; esac
    fi
  done
  exit "$status"
}

fail() {
  printf 'macos_player_release: %s result=fail\n' "$1" >&2
  exit 1
}

pending() {
  printf 'macos_player_release: status=pending reason=%s result=pending\n' "$1"
  exit 0
}

json_value() {
  local file="$1" expression="$2"
  python3 - "$file" "$expression" <<'PY'
import json
import sys

try:
    value = json.load(open(sys.argv[1], encoding="utf-8"))
    for item in sys.argv[2].split("."):
        value = value[item]
except (OSError, ValueError, KeyError, TypeError):
    raise SystemExit(1)
if isinstance(value, bool):
    print("true" if value else "false")
elif isinstance(value, (str, int, float)):
    print(value)
else:
    raise SystemExit(1)
PY
}

ensure_roots() {
  [[ -d "$BUILD_ROOT" && ! -L "$BUILD_ROOT" ]] || fail 'dedicated build tree is unavailable'
  [[ ! -L "$ARTIFACTS" && ! -L "$STAGING_PARENT" ]] || fail 'artifact or staging directory is redirected'
  mkdir -p "$ARTIFACTS" "$STAGING_PARENT"
  local build_real artifacts_real staging_real
  build_real="$(cd "$BUILD_ROOT" && pwd -P)"
  artifacts_real="$(cd "$ARTIFACTS" && pwd -P)"
  staging_real="$(cd "$STAGING_PARENT" && pwd -P)"
  case "$artifacts_real/" in "$build_real"/*) ;; *) fail 'artifact output escaped the build tree' ;; esac
  case "$staging_real/" in "$build_real"/*) ;; *) fail 'staging output escaped the build tree' ;; esac
}

ensure_local_evidence() {
  python3 "$EVIDENCE_TOOL" || fail 'local source and artifact evidence could not be recorded'
  [[ -f "$LOCAL_EVIDENCE" && ! -L "$LOCAL_EVIDENCE" ]] || fail 'local release evidence is unavailable'
}

source_gate_status() {
  local output
  output="$("$SOURCE_GATE")" || fail 'source gate evaluation failed'
  printf '%s\n' "$output"
  case "$output" in *'status=pass'*) return 0 ;; *) return 1 ;; esac
}

developer_identities() {
  security find-identity -v -p codesigning 2>/dev/null |
    sed -nE 's/^[[:space:]]*[0-9]+\)[[:space:]]+[A-Fa-f0-9]+ "(Developer ID Application:[^"]+)"$/\1/p'
}

check_notary_profile() {
  local profile="${LIBFUTURO_NOTARY_PROFILE:-}"
  [[ -n "$profile" ]] || return 1
  xcrun notarytool history --keychain-profile "$profile" --output-format json >/dev/null 2>&1
}

preflight() {
  ensure_roots
  ensure_local_evidence
  local source_clean signature ticket identity_count notary_state hosted_output hosted_ready identities identity_state evidence_path
  local local_complete local_integrity final_ready current_commit current_fingerprint final_commit final_fingerprint final_digest actual_final_digest release_eligible
  evidence_path="$LOCAL_EVIDENCE"
  source_clean="$(json_value "$evidence_path" source.clean 2>/dev/null || printf false)"
  signature="$(json_value "$evidence_path" product.signature.classification 2>/dev/null || printf invalid)"
  ticket="$(json_value "$evidence_path" product.signature.notarization_ticket 2>/dev/null || printf invalid)"
  local_complete=true
  [[ "$(json_value "$LOCAL_EVIDENCE" product.bundle_identifier 2>/dev/null || true)" = org.libfuturo.player ]] || local_complete=false
  [[ "$(json_value "$LOCAL_EVIDENCE" product.version 2>/dev/null || true)" = 0.4.0 ]] || local_complete=false
  [[ "$(json_value "$LOCAL_EVIDENCE" profile.id 2>/dev/null || true)" = muhtari-ntsc-v1 ]] || local_complete=false
  [[ "$(json_value "$LOCAL_EVIDENCE" profile.api_revision 2>/dev/null || true)" = 7 ]] || local_complete=false
  [[ "$(json_value "$LOCAL_EVIDENCE" profile.source_revision 2>/dev/null || true)" =~ ^[0-9a-f]{40}$ ]] || local_complete=false
  [[ "$(json_value "$LOCAL_EVIDENCE" product.architecture 2>/dev/null || true)" = arm64 ]] || local_complete=false
  [[ "$(json_value "$LOCAL_EVIDENCE" artifact.sha256 2>/dev/null || true)" =~ ^[0-9a-f]{64}$ ]] || local_complete=false
  [[ "$(json_value "$LOCAL_EVIDENCE" product.signature.integrity_valid 2>/dev/null || true)" = true ]] || local_complete=false
  local_integrity=true
  [[ "$local_complete" = true ]] || local_integrity=false

  final_ready=false
  if [[ -f "$FINAL_EVIDENCE" && -f "$FINAL_ARCHIVE" ]]; then
    release_eligible="$(json_value "$FINAL_EVIDENCE" release_eligible 2>/dev/null || printf false)"
    final_commit="$(json_value "$FINAL_EVIDENCE" source.commit 2>/dev/null || true)"
    final_fingerprint="$(json_value "$FINAL_EVIDENCE" source.worktree_fingerprint_sha256 2>/dev/null || true)"
    current_commit="$(json_value "$LOCAL_EVIDENCE" source.commit 2>/dev/null || true)"
    current_fingerprint="$(json_value "$LOCAL_EVIDENCE" source.worktree_fingerprint_sha256 2>/dev/null || true)"
    final_digest="$(json_value "$FINAL_EVIDENCE" artifact.sha256 2>/dev/null || true)"
    actual_final_digest="$(/usr/bin/shasum -a 256 "$FINAL_ARCHIVE" | awk '{print $1}')"
    [[ "$release_eligible" = true && "$final_commit" = "$current_commit" &&
       "$final_fingerprint" = "$current_fingerprint" && "$final_digest" = "$actual_final_digest" &&
       "$(json_value "$FINAL_EVIDENCE" product.signature.classification 2>/dev/null || true)" = developer-id &&
       "$(json_value "$FINAL_EVIDENCE" product.signature.notarization_ticket 2>/dev/null || true)" = valid ]] &&
      final_ready=true
  fi

  identities="$(developer_identities || true)"
  identity_count="$(printf '%s\n' "$identities" | sed '/^$/d' | wc -l | tr -d '[:space:]')"
  if [[ "$identity_count" -gt 0 ]]; then identity_state=available; else identity_state=pending; fi
  hosted_ready=false
  hosted_output="$("$SOURCE_GATE")" || fail 'source gate evaluation failed'
  printf '%s\n' "$hosted_output"
  case "$hosted_output" in *'status=pass'*) hosted_ready=true ;; esac
  if [[ "$source_clean" = true && "$hosted_ready" = true && "$local_complete" = true ]]; then
    if check_notary_profile; then notary_state=verified; else notary_state=pending; fi
  else
    notary_state=deferred
  fi
  if [[ "$source_clean" = true && "$hosted_ready" = true && "$local_integrity" = true &&
        "$identity_state" = available && "$notary_state" = verified && "$final_ready" = true ]]; then
    printf '%s\n' 'macos_player_release_preflight: evidence=final source=clean hosted-source=pass developer-id=available notarization-profile=verified result=ready-to-publish'
  elif [[ "$source_clean" = true && "$hosted_ready" = true && "$local_integrity" = true &&
          "$identity_state" = available && "$notary_state" = verified && ! -e "$FINAL_EVIDENCE" ]]; then
    printf '%s\n' 'macos_player_release_preflight: evidence=local source=clean hosted-source=pass developer-id=available notarization-profile=verified result=ready-to-sign'
  else
    printf 'macos_player_release_preflight: evidence=%s source-clean=%s hosted-source=%s developer-id=%s notarization-profile=%s local-signature=%s final-ticket=%s result=pending\n' \
      "$([[ -f "$FINAL_EVIDENCE" ]] && printf final || printf local-only)" \
      "$source_clean" "$([[ "$hosted_ready" = true ]] && printf pass || printf pending)" \
      "$identity_state" "$notary_state" "$signature" "$ticket"
  fi
}

require_release_preflight() {
  local output
  output="$(preflight)" || fail 'release preflight failed'
  printf '%s\n' "$output"
  case "$output" in *'result=ready-to-sign'*) ;; *) pending 'source-or-apple-release-gate-not-satisfied' ;; esac
}

sign_notarize() {
  [[ ! -e "$FINAL_EVIDENCE" && ! -e "$FINAL_ARCHIVE" ]] || pending 'final-release-artifact-already-exists'
  require_release_preflight
  # Refuse before signing: publish would reject the tag after notarization.
  local repo
  repo="$(json_value "$MAPPING" repository 2>/dev/null || true)"
  [[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || pending 'authorized-publication-target-unavailable'
  if gh api "repos/$repo/git/ref/tags/$RELEASE_TAG" >/dev/null 2>&1; then
    pending 'release-tag-already-exists'
  fi
  local identities identity profile work_dir app submission_zip result_file submission_id status submit_exit
  identities="$(developer_identities)"
  [[ -n "$identities" ]] || pending 'developer-id-identity-unavailable'
  if [[ -n "${LIBFUTURO_DEVELOPER_IDENTITY:-}" ]]; then
    identity="$LIBFUTURO_DEVELOPER_IDENTITY"
    printf '%s\n' "$identities" | grep -Fqx -- "$identity" || fail 'configured Developer ID identity is not valid locally'
  else
    [[ "$(printf '%s\n' "$identities" | sed '/^$/d' | wc -l | tr -d '[:space:]')" = 1 ]] ||
      pending 'multiple-developer-id-identities-require-explicit-selection'
    identity="$identities"
  fi
  profile="${LIBFUTURO_NOTARY_PROFILE:-}"
  [[ -n "$profile" ]] || pending 'notarytool-keychain-profile-not-configured'
  [[ -d "$PRODUCT_APP" && -x "$SUPERVISOR" ]] || fail 'product app or supervisor is unavailable'
  work_dir="$(mktemp -d "$STAGING_PARENT/release.XXXXXX")"
  WORK_DIR="$work_dir"
  trap cleanup EXIT
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  case "$work_dir/" in "$STAGING_PARENT"/*) ;; *) fail 'release work area escaped staging tree' ;; esac
  app="$work_dir/LibFuturo.app"
  submission_zip="$work_dir/LibFuturo-0.4.0-notary-submission.zip"
  result_file="$ARTIFACTS/notary-submission-result.json"
  [[ ! -L "$result_file" && ! -L "$ARTIFACTS/notary-submission-log.json" ]] ||
    fail 'notary output path is redirected'
  /usr/bin/ditto "$PRODUCT_APP" "$app" || fail 'could not prepare the release app copy'
  /usr/bin/codesign --force --options runtime --timestamp --sign "$identity" "$app" ||
    fail 'Developer ID signing failed'
  /usr/bin/codesign --verify --deep --strict "$app" || fail 'signed app verification failed'
  local signature_detail
  signature_detail="$(/usr/bin/codesign -dv --verbose=4 "$app" 2>&1)" || fail 'signed app metadata could not be read'
  printf '%s\n' "$signature_detail" | grep -Fq "Authority=$identity" || fail 'signed app identity does not match the selected certificate'
  printf '%s\n' "$signature_detail" | grep -Eq 'flags=.*runtime' || fail 'hardened runtime is not enabled'
  printf '%s\n' "$signature_detail" | grep -Eq '^Timestamp=' || fail 'secure code-signing timestamp is missing'
  /usr/bin/ditto -c -k --keepParent "$app" "$submission_zip" || fail 'notary submission archive failed'
  submit_exit=0
  xcrun notarytool submit "$submission_zip" --keychain-profile "$profile" --wait \
    --output-format json >"$result_file" 2>/dev/null || submit_exit=$?
  status="$(python3 - "$result_file" <<'PY'
import json, sys
try:
    print(json.load(open(sys.argv[1], encoding="utf-8")).get("status", "unknown"))
except (OSError, ValueError):
    print("unknown")
PY
  )"
  submission_id="$(json_value "$result_file" id 2>/dev/null || true)"
  [[ -n "$submission_id" ]] || fail 'Apple notarization submission id is missing'
  xcrun notarytool log "$submission_id" --keychain-profile "$profile" \
    "$ARTIFACTS/notary-submission-log.json" >/dev/null 2>&1 || fail 'Apple notarization log could not be retrieved'
  [[ $submit_exit -eq 0 && "$status" = Accepted ]] || fail 'Apple did not accept the notarization submission'
  xcrun stapler staple "$app" >/dev/null 2>&1 || fail 'notarization ticket stapling failed'
  xcrun stapler validate "$app" >/dev/null 2>&1 || fail 'stapled notarization ticket did not validate'
  local temp_archive final_digest final_output
  temp_archive="$work_dir/LibFuturo-0.4.0.zip"
  /usr/bin/ditto -c -k --keepParent "$app" "$temp_archive" || fail 'final archive rebuild failed'
  python3 "$ARCHIVE_CHECKER" --archive "$temp_archive" --scratch-root "$STAGING_PARENT" ||
    fail 'post-staple archive validation failed'
  final_digest="$(/usr/bin/shasum -a 256 "$temp_archive" | awk '{print $1}')"
  [[ "$final_digest" =~ ^[0-9a-f]{64}$ ]] || fail 'final archive digest is invalid'
  [[ ! -e "$FINAL_ARCHIVE" && ! -L "$FINAL_ARCHIVE" && ! -L "$FINAL_EVIDENCE" ]] || fail 'final release output already exists or is redirected'
  /bin/mv "$temp_archive" "$FINAL_ARCHIVE"
  final_output="$FINAL_EVIDENCE.tmp"
  python3 - "$LOCAL_EVIDENCE" "$final_output" "$FINAL_ARCHIVE" "$final_digest" "$submission_id" <<'PY'
import json, sys
from pathlib import Path

source, target, archive, digest, submission = sys.argv[1:]
evidence = json.loads(Path(source).read_text(encoding="utf-8"))
evidence["classification"] = "signed-and-notarized-release-candidate"
evidence["release_eligible"] = True
evidence["product"]["signature"] = {
    "classification": "developer-id",
    "integrity_valid": True,
    "notarization_ticket": "valid",
}
evidence["artifact"] = {"name": Path(archive).name, "sha256": digest}
evidence["hosted_source_gate"] = "pass"
evidence["notarization"] = {"status": "Accepted", "submission_id": submission}
Path(target).write_text(json.dumps(evidence, indent=2, sort_keys=True) + "\n", encoding="utf-8")
PY
  /bin/mv "$final_output" "$FINAL_EVIDENCE"
  rm -rf -- "$work_dir"
  WORK_DIR=""
  trap - EXIT HUP INT TERM
  printf 'macos_player_release: signed=developer-id notarization=accepted archive=%s sha256=%s result=pass\n' \
    "$(basename "$FINAL_ARCHIVE")" "$final_digest"
}

publish_and_install() {
  ensure_roots
  [[ -f "$FINAL_EVIDENCE" && ! -L "$FINAL_EVIDENCE" && -f "$FINAL_ARCHIVE" && ! -L "$FINAL_ARCHIVE" ]] ||
    pending 'signed-notarized-final-artifact-unavailable'
  python3 "$EVIDENCE_TOOL" || fail 'current local source/artifact evidence could not be refreshed'
  local eligible recorded_digest actual_digest repo source_commit version
  eligible="$(json_value "$FINAL_EVIDENCE" release_eligible 2>/dev/null || printf false)"
  [[ "$eligible" = true ]] || pending 'final-release-evidence-not-eligible'
  [[ "$(json_value "$FINAL_EVIDENCE" source.commit 2>/dev/null || true)" = "$(json_value "$LOCAL_EVIDENCE" source.commit 2>/dev/null || true)" &&
     "$(json_value "$FINAL_EVIDENCE" source.worktree_fingerprint_sha256 2>/dev/null || true)" = "$(json_value "$LOCAL_EVIDENCE" source.worktree_fingerprint_sha256 2>/dev/null || true)" &&
     "$(json_value "$LOCAL_EVIDENCE" source.clean 2>/dev/null || true)" = true ]] ||
    pending 'source-changed-after-final-release-validation'
  source_gate_status || pending 'exact-hosted-source-gate-not-passed'
  repo="$(json_value "$MAPPING" repository 2>/dev/null || true)"
  source_commit="$(json_value "$FINAL_EVIDENCE" source.commit 2>/dev/null || true)"
  version="$(json_value "$FINAL_EVIDENCE" product.version 2>/dev/null || true)"
  recorded_digest="$(json_value "$FINAL_EVIDENCE" artifact.sha256 2>/dev/null || true)"
  actual_digest="$(/usr/bin/shasum -a 256 "$FINAL_ARCHIVE" | awk '{print $1}')"
  [[ "$version" = "$RELEASE_VERSION" && "$recorded_digest" = "$actual_digest" ]] ||
    pending 'final-archive-identity-or-digest-mismatch'
  [[ "$(json_value "$FINAL_EVIDENCE" product.signature.classification 2>/dev/null || true)" = developer-id &&
     "$(json_value "$FINAL_EVIDENCE" product.signature.notarization_ticket 2>/dev/null || true)" = valid ]] ||
    pending 'developer-id-signature-or-notarization-ticket-unverified'
  [[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ && "$source_commit" =~ ^[0-9a-f]{40,64}$ ]] ||
    pending 'authorized-publication-target-unavailable'
  command -v gh >/dev/null 2>&1 || pending 'github-cli-unavailable'
  if gh api "repos/$repo/git/ref/tags/$RELEASE_TAG" >/dev/null 2>&1; then
    pending 'release-tag-already-exists'
  fi
  local release_notes download_dir download_digest staged_app applications install_temp backup
  download_dir="$(mktemp -d "$STAGING_PARENT/publish-preflight.XXXXXX")"
  DOWNLOAD_DIR="$download_dir"
  trap cleanup EXIT
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  python3 "$ARCHIVE_CHECKER" --archive "$FINAL_ARCHIVE" --scratch-root "$STAGING_PARENT" ||
    fail 'final archive failed pre-publication validation'
  local extracted="$download_dir/extracted"
  mkdir "$extracted"
  /usr/bin/ditto -x -k "$FINAL_ARCHIVE" "$extracted" || fail 'final archive extraction failed'
  staged_app="$extracted/LibFuturo.app"
  xcrun stapler validate "$staged_app" >/dev/null 2>&1 || fail 'final app ticket did not validate before publication'
  "$SUPERVISOR" "$staged_app" || fail 'final app staged launch failed before publication'
  release_notes="$ARTIFACTS/release-notes.txt"
  cat >"$release_notes" <<'NOTES'
LibFuturo 0.4.0 is a macOS arm64 player for caller-selected content. See the included notices and the project documentation for scope and limitations.
NOTES
  gh release create "$RELEASE_TAG" "$FINAL_ARCHIVE" --repo "$repo" \
    --target "$source_commit" --title "LibFuturo $RELEASE_TAG" --notes-file "$release_notes" ||
    fail 'GitHub release publication failed'
  /bin/rm -rf -- "$download_dir"
  download_dir="$(mktemp -d "$STAGING_PARENT/published.XXXXXX")"
  DOWNLOAD_DIR="$download_dir"
  case "$download_dir/" in "$STAGING_PARENT"/*) ;; *) fail 'published staging escaped build tree' ;; esac
  gh release download "$RELEASE_TAG" --repo "$repo" --pattern "$(basename "$FINAL_ARCHIVE")" \
    --dir "$download_dir" >/dev/null || fail 'published archive download failed'
  download_digest="$(/usr/bin/shasum -a 256 "$download_dir/$(basename "$FINAL_ARCHIVE")" | awk '{print $1}')"
  [[ "$download_digest" = "$recorded_digest" ]] || fail 'published archive digest does not match release evidence'
  python3 "$ARCHIVE_CHECKER" --archive "$download_dir/$(basename "$FINAL_ARCHIVE")" \
    --scratch-root "$STAGING_PARENT" || fail 'published archive validation failed'
  extracted="$download_dir/extracted"
  mkdir "$extracted"
  /usr/bin/ditto -x -k "$download_dir/$(basename "$FINAL_ARCHIVE")" "$extracted" ||
    fail 'published archive extraction failed'
  staged_app="$extracted/LibFuturo.app"
  xcrun stapler validate "$staged_app" >/dev/null 2>&1 || fail 'published app ticket did not validate'
  "$SUPERVISOR" "$staged_app" || fail 'published app staging launch failed'

  applications="${HOME:?}/Applications"
  mkdir -p "$applications"
  applications="$(cd "$applications" && pwd -P)"
  [[ "$applications" = "${HOME}/Applications" ]] || fail 'user Applications directory resolved unexpectedly'
  install_temp="$applications/.LibFuturo.app.new.$$"
  backup="$applications/.LibFuturo.app.old.$$"
  INSTALL_TEMP="$install_temp"
  BACKUP="$backup"
  [[ ! -e "$install_temp" && ! -e "$backup" ]] || fail 'temporary Applications path already exists'
  /usr/bin/ditto "$staged_app" "$install_temp" || fail 'verified app could not be staged for installation'
  python3 "$ARCHIVE_CHECKER" --bundle "$install_temp" || fail 'installed app candidate failed product checks'
  if [[ -e "$applications/LibFuturo.app" ]]; then
    BACKUP="$backup"
    /bin/mv "$applications/LibFuturo.app" "$backup" || fail 'existing app could not be preserved for replacement'
  fi
  if ! /bin/mv "$install_temp" "$applications/LibFuturo.app"; then
    [[ ! -e "$backup" ]] || /bin/mv "$backup" "$applications/LibFuturo.app"
    BACKUP=""
    fail 'verified app could not be installed'
  fi
  INSTALLED_NEW=true
  if ! "$SUPERVISOR" "$applications/LibFuturo.app"; then
    /bin/rm -rf -- "$applications/LibFuturo.app"
    [[ ! -e "$backup" ]] || /bin/mv "$backup" "$applications/LibFuturo.app"
    BACKUP=""
    INSTALLED_NEW=false
    fail 'installed app launch failed; previous install restored when present'
  fi
  [[ ! -e "$backup" ]] || /bin/rm -rf -- "$backup"
  BACKUP=""
  INSTALLED_NEW=false
  INSTALL_TEMP=""
  python3 - "$ARTIFACTS/installed-dogfood.json" "$version" "$recorded_digest" <<'PY'
import json, sys
from pathlib import Path
Path(sys.argv[1]).write_text(json.dumps({
    "version": sys.argv[2],
    "archive_sha256": sys.argv[3],
    "install_location": "~/Applications/LibFuturo.app",
    "launch": "pass",
    "classification": "released-artifact-dogfood",
}, indent=2, sort_keys=True) + "\n", encoding="utf-8")
PY
  rm -rf -- "$download_dir"
  DOWNLOAD_DIR=""
  trap - EXIT HUP INT TERM
  printf 'macos_player_release: published=true installed=~/Applications/LibFuturo.app version=%s sha256=%s launch=pass result=pass\n' \
    "$version" "$recorded_digest"
}

case "${1:-}" in
  --preflight)
    [[ $# -eq 1 ]] || fail 'usage: release-macos-player.sh --preflight | --sign-and-notarize | --publish-and-install'
    preflight
    ;;
  --sign-and-notarize)
    [[ $# -eq 1 ]] || fail 'usage: release-macos-player.sh --preflight | --sign-and-notarize | --publish-and-install'
    sign_notarize
    ;;
  --publish-and-install)
    [[ $# -eq 1 ]] || fail 'usage: release-macos-player.sh --preflight | --sign-and-notarize | --publish-and-install'
    publish_and_install
    ;;
  -h|--help)
    printf '%s\n' 'Usage: ./scripts/release-macos-player.sh --preflight | --sign-and-notarize | --publish-and-install'
    ;;
  *)
    fail 'usage: release-macos-player.sh --preflight | --sign-and-notarize | --publish-and-install'
    ;;
esac
