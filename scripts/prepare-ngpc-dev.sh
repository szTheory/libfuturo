#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Build a local, unreleased Neo Geo Pocket Color payload for development:
#   scripts/prepare-ngpc-dev.sh <candidate zip>
# It unpacks the pinned GeoSatchel candidate, copies the built release folder,
# refreshes the player sources and attaches the module. Everything is written
# under .local/ngpc/; build/browser-player/dist is only read. Nothing here is
# packaged or published. Repeat after changing player sources.
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo 'Usage: scripts/prepare-ngpc-dev.sh <candidate zip>' >&2
  exit 2
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly candidate="$1"
readonly expected=e1b46ee27644d1801f689be92c498babf8896529144d651efe7a57e39ccc9f58
readonly release="$root/build/browser-player/dist"
readonly source="$root/examples/browser-player"
readonly module="$root/.local/ngpc/rc1"
readonly player="$root/.local/ngpc/player"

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
if [[ ! -f "$release/manifest.json" ]]; then
  echo 'error: no built player; run scripts/play-web.sh --build-only' >&2
  exit 1
fi

# The archive is data: it is unpacked into an empty directory and nothing in it
# is run from here. Only the player loads the module and its wasm.
rm -rf "$module" "$player"
mkdir -p "$module"
unzip -q "$candidate" -d "$module"
cp -R "$release" "$player"

for file in "$player"/*.mjs "$player"/*.js "$player"/*.css "$player"/*.html \
    "$player"/*.svg "$player"/NOTICE*; do
  name="${file##*/}"
  if [[ -f "$file" && -f "$source/$name" ]]; then
    cp "$source/$name" "$file"
  fi
done

node --input-type=module - "$player" <<'NODE'
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
const [player] = process.argv.slice(2);
const path = join(player, "manifest.json");
const manifest = JSON.parse(readFileSync(path, "utf8"));
for (const file of manifest.files) {
  const data = readFileSync(join(player, file.name));
  file.bytes = data.length;
  file.sha256 = createHash("sha256").update(data).digest("hex");
}
writeFileSync(path, JSON.stringify(manifest, null, 2) + "\n");
NODE

bash "$root/scripts/attach-web-core.sh" "$module" "$player" ngpc
echo 'Prepared .local/ngpc/player with the ngpc module attached'
