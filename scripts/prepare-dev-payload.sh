#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Shared step of the local, unreleased core payloads:
#   scripts/prepare-dev-payload.sh <module folder> <player folder> <system>
# It copies the built release folder, refreshes the player sources and attaches
# one module. build/browser-player/dist is only read. The player folder is
# replaced, so it must be under .local/. Nothing here is packaged or published.
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo 'Usage: scripts/prepare-dev-payload.sh <module folder> <player folder> <system>' >&2
  exit 2
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly module="$1"
readonly player="$2"
readonly system="$3"
readonly release="$root/build/browser-player/dist"
readonly source="$root/examples/browser-player"

case "$player" in
  *..*) echo 'error: the player folder must not contain ..' >&2; exit 2 ;;
  "$root/.local/"*) ;;
  *) echo 'error: the player folder must be under .local/' >&2; exit 2 ;;
esac
if [[ ! -f "$release/manifest.json" ]]; then
  echo 'error: no built player; run scripts/play-web.sh --build-only' >&2
  exit 1
fi

rm -rf "$player"
mkdir -p "$(dirname "$player")"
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

bash "$root/scripts/attach-web-core.sh" "$module" "$player" "$system"
