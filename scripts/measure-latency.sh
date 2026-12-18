#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Browser-versus-native latency and frame-spacing comparison for one Atari 7800
# cartridge (Asteroids, NTSC) on this Mac. Opens a small probe window, a Chrome
# window and the installed LibFuturo app, about four minutes in all. Run it once;
# never loop it.
#
#   scripts/measure-latency.sh                  everything, new evidence folder
#   scripts/measure-latency.sh --rom FILE       one-off cartridge path
#   scripts/measure-latency.sh --reuse latest   keep finished steps, run the rest
#   scripts/measure-latency.sh --only core      headless core frames only
#
# The cartridge comes from --rom, else LIBFUTURO_ASTEROIDS_ROM in the
# environment, else that key in .local/playtest.env (Git-ignored). Evidence goes
# to .local/playtest/latency/<timestamp>/; summary.json there has no paths.
# Needs: scripts/play-web.sh --build-only, the app in ~/Applications, Node,
# Xcode command-line tools, Google Chrome, and Screen Recording and
# Accessibility permission for the terminal.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
command -v node >/dev/null || { printf '%s\n' 'error: Node is required' >&2; exit 2; }
exec node "$ROOT_DIR/tests/latency/measure.mjs" "$@"
