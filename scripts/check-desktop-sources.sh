#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Single static source guard shared by every desktop gate script. The main
# process must never reach for a renderer or network escape: no webSecurity
# off, no CSP bypass, no loadFile or file: loadURL, no file access flag, no
# file:// URL, no local server, and no process-global shortcut registrar
# (menu accelerators are focused-app only; a global shortcut hijacks other apps).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly ELECTRON_DIR="$ROOT_DIR/electron"
readonly FORBIDDEN='webSecurity[[:space:]]*:[[:space:]]*false|bypassCSP|loadFile\(|loadURL\(["'"'"']file:|--allow-file-access-from-files|file://|createServer|\.listen\(|globalShortcut|electron-updater|autoUpdater|addRecentDocument'

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

[[ -d "$ELECTRON_DIR" ]] || die "electron/ is missing"

status=0
matches="$(grep -REn "$FORBIDDEN" "$ELECTRON_DIR")" || status=$?
if [[ "$status" -gt 1 ]]; then
  # grep exit 2 is an unreadable file or bad pattern, not "no match". A broken
  # guard must not report the sources clean.
  die "the source guard failed to run (grep exit $status)"
fi
if [[ "$status" -eq 0 ]]; then
  # The packaged smoke's CSP negative control attempts one file: fetch from the
  # page to prove the policy blocks it. That is a page-side probe inside an
  # executeJavaScript string, not a main-process load, so exactly that line is
  # exempt. The whole matched line must equal the probe; any other file://
  # occurrence, and any extra construct on the same line, still fails.
  unexpected="$(printf '%s\n' "$matches" \
    | grep -vE '^[^:]+:[0-9]+:[[:space:]]*await fetch\("file:///etc/hosts"\);[[:space:]]*$' \
    || true)"
  if [[ -n "$unexpected" ]]; then
    printf '%s\n' "$unexpected" >&2
    die "electron/ contains a forbidden renderer or network construct"
  fi
fi

printf 'Desktop sources clean\n'

# Second guard: the sandbox-disable switch must appear nowhere in the builder
# config, the desktop scripts or the workflow. This script names the literal it
# forbids, so it is deliberately not in the scanned list (scanning itself would
# always fail). A grep exit of 2 means the guard could not run; fail loudly
# rather than report clean.
readonly SANDBOX_SWITCH='--no-sandbox'
readonly SANDBOX_FILES=(
  "$ROOT_DIR/package.json"
  "$ROOT_DIR/scripts/package-desktop.sh"
  "$ROOT_DIR/scripts/run-desktop-smoke.mjs"
  "$ROOT_DIR/scripts/install-desktop-app.sh"
  "$ROOT_DIR/scripts/check-desktop-package.sh"
  "$ROOT_DIR/scripts/check-desktop-clean-stage.sh"
  "$ROOT_DIR/scripts/stage-desktop-payload.sh"
  "$ROOT_DIR/scripts/verify-desktop-payload.sh"
  "$ROOT_DIR/scripts/desktop-archive.mjs"
  "$ROOT_DIR/scripts/record-desktop-artifact.mjs"
  "$ROOT_DIR/scripts/check-desktop-release.sh"
  "$ROOT_DIR/scripts/release-desktop.sh"
  "$ROOT_DIR/.github/workflows/desktop.yml"
)

status=0
grep -n -- "$SANDBOX_SWITCH" "${SANDBOX_FILES[@]}" || status=$?
if [[ "$status" -eq 0 ]]; then
  die "a scanned file contains the sandbox-disable switch"
fi
if [[ "$status" -gt 1 ]]; then
  die "the sandbox guard failed to run (grep exit $status)"
fi

printf 'No sandbox-disable switch in the config, desktop scripts or workflow\n'

# Third guard: no user-visible old product name. The scanner allows only the
# frozen profile literals, their tests and the historical published 0.1.0
# artifact names; it fails on every other retired-name surface.
node "$ROOT_DIR/scripts/desktop-rename.mjs" --check
