#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Build a local, unreleased Neo Geo (Glueyneo) payload for development:
#   scripts/prepare-glueyneo-dev.sh [module folder]
# The module folder is the output of scripts/build-web-glueyneo.sh, by default
# .local/glueyneo/web. The payload is written to .local/glueyneo/player.
# Nothing here is packaged or published. Repeat after changing player sources.
set -euo pipefail

if [[ $# -gt 1 ]]; then
  echo 'Usage: scripts/prepare-glueyneo-dev.sh [module folder]' >&2
  exit 2
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly module="${1:-"$root/.local/glueyneo/web"}"

if [[ ! -f "$module/libfuturo-neogeo.mjs" || ! -f "$module/libfuturo-neogeo.wasm" ]]; then
  echo 'error: no Neo Geo module; run scripts/build-web-glueyneo.sh' >&2
  exit 1
fi

bash "$root/scripts/prepare-dev-payload.sh" "$module" "$root/.local/glueyneo/player" neogeo
echo 'Prepared .local/glueyneo/player with the neogeo module attached'
