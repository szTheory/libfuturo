#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Build a local, unreleased Neo Geo Pocket Color payload for development:
#   scripts/prepare-ngpc-dev.sh <candidate zip>
# It unpacks the pinned GeoSatchel candidate and attaches its module to a copy
# of the built player. Everything is written under .local/ngpc/. Nothing here is
# packaged or published. Repeat after changing player sources.
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo 'Usage: scripts/prepare-ngpc-dev.sh <candidate zip>' >&2
  exit 2
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly candidate="$1"
readonly expected=e1b46ee27644d1801f689be92c498babf8896529144d651efe7a57e39ccc9f58
readonly module="$root/.local/ngpc/rc1"

[[ -f "$candidate" ]] || { echo 'error: the candidate zip was not found' >&2; exit 1; }
actual="$(node -e '
  const { createHash } = require("node:crypto");
  const bytes = require("node:fs").readFileSync(process.argv[1]);
  process.stdout.write(createHash("sha256").update(bytes).digest("hex"));
' "$candidate")"
if [[ "$actual" != "$expected" ]]; then
  echo "error: candidate SHA-256 is $actual, expected $expected" >&2
  exit 1
fi
# The archive is data: it is unpacked into an empty directory and nothing in it
# is run from here. Only the player loads the module and its wasm.
rm -rf "$module"
mkdir -p "$module"
unzip -q "$candidate" -d "$module"

bash "$root/scripts/prepare-dev-payload.sh" "$module" "$root/.local/ngpc/player" ngpc
echo 'Prepared .local/ngpc/player with the ngpc module attached'
