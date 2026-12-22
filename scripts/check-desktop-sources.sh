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
grep -REn "$FORBIDDEN" "$ELECTRON_DIR" || status=$?
if [[ "$status" -eq 0 ]]; then
  die "electron/ contains a forbidden renderer or network construct"
fi
if [[ "$status" -gt 1 ]]; then
  # grep exit 2 is an unreadable file or bad pattern, not "no match". A broken
  # guard must not report the sources clean.
  die "the source guard failed to run (grep exit $status)"
fi

printf 'Desktop sources clean\n'
