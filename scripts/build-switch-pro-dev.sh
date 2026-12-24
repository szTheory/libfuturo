#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Build an opt-in Node-API module for the local Electron main process.
set -euo pipefail
cd "$(dirname "$0")/.."
output=${1:?Provide the output .node path}
headers=${2:?Provide the Node-API include directory containing node_api.h}
work=$(mktemp -d "${TMPDIR:-/tmp}/futuro-controller.XXXXXX")
trap 'rm -rf "$work"' EXIT
clang -I"$headers" -c scripts/switch-pro-addon.c -o "$work/adapter.o"
swiftc -swift-version 5 -D NODE_ADDON -parse-as-library -emit-library \
  -module-cache-path "$work/cache" scripts/switch-pro-dev.swift "$work/adapter.o" \
  -Xlinker -undefined -Xlinker dynamic_lookup -o "$output"
