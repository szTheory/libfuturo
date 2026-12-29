#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# TurboGrafx-16 and PC Engine HuCards. Unlike the other web cores this one is
# not compiled here: DuoSpool publishes a ready provider, pinned by version and
# digest. The module is wasm64, so it needs a browser with WebAssembly memory64.
#   scripts/build-web-duospool.sh [output] [payload]
# Writes libfuturo-pce.mjs, libfuturo-pce.wasm, the two files the module imports,
# core.json, its licences and its authored test cards. Needs curl and unzip.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
out=${1:-"$root/build/browser-player/duospool"}
payload=${2:-}
readonly version=v1.24-preview.2
readonly revision=19beeed9e7dda6fa48be9b0bbf682ccf59c95b4d
readonly archive="duospool-futuroplayer-$version.zip"
readonly archive_sha256=710c7489a7868dd405f2e64824926b9cf1b014fa713d1c5d469461cab32439ea

mkdir -p "$out/dl"
out=$(cd "$out" && pwd -P)

sha256_of() { shasum -a 256 "$1" | awk '{print $1}'; }
if [[ ! -f "$out/dl/$archive" ]]; then
  curl -fsSL --max-time 120 -o "$out/dl/$archive.part" \
    "https://github.com/szTheory/duospool/releases/download/$version/$archive"
  mv "$out/dl/$archive.part" "$out/dl/$archive"
fi
[[ "$(sha256_of "$out/dl/$archive")" == "$archive_sha256" ]] \
  || { printf 'error: %s does not match its pinned digest\n' "$archive" >&2; exit 1; }

# A fresh folder for the downloaded files, removed when the script ends.
unpacked=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-duospool.XXXXXX")
trap 'rm -rf "${unpacked:?}"' EXIT
unzip -q "$out/dl/$archive" -d "$unpacked"
(cd "$unpacked" && shasum -a 256 -c PROVIDER-SHA256SUMS >/dev/null)

mkdir -p "$out/licenses" "$out/test-cards"
# The wasm keeps the player's naming: the player passes its location to the
# module. candidate.mjs and facade.mjs are imported by name, so they keep theirs.
cp "$unpacked/pce-module.mjs" "$out/libfuturo-pce.mjs"
cp "$unpacked/candidate.wasm" "$out/libfuturo-pce.wasm"
cp "$unpacked/candidate.mjs" "$unpacked/facade.mjs" "$out/"
cp "$unpacked"/LICENSE-* "$unpacked/COPYRIGHT-musl" "$unpacked/NOTICE-palette.md" \
  "$unpacked/PROVENANCE.md" "$out/licenses/"
cp "$unpacked/controls.pce" "$unpacked/consumer-io.pce" "$out/test-cards/"

printf '{"core":"duospool","version":"%s","sourceRevision":"%s","apiRevision":1,"abiRevision":1,"behaviorRevision":1,"buildId":"duospool-libfuturo-%s+%s","profiles":["duospool-pce-hucard-2btn-v1"],"configurations":["duospool-hucard-default","duospool-hucard-pc-engine"]}\n' \
  "$version" "$revision" "$version" "${revision:0:12}" > "$out/core.json"
printf 'Prepared %s\n' "$out/libfuturo-pce.mjs"
(cd "$out" && shasum -a 256 libfuturo-pce.mjs libfuturo-pce.wasm candidate.mjs facade.mjs)

if [[ -n "$payload" ]]; then
  bash "$root/scripts/attach-web-core.sh" "$out" "$payload" pce
fi
