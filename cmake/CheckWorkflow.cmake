cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED WORKFLOW_FILE OR WORKFLOW_FILE STREQUAL "")
  set(WORKFLOW_FILE "${CMAKE_CURRENT_LIST_DIR}/../.github/workflows/native.yml")
endif()
if(NOT EXISTS "${WORKFLOW_FILE}")
  message(FATAL_ERROR "workflow contract: file does not exist: ${WORKFLOW_FILE}")
endif()

get_filename_component(_workflow_name "${WORKFLOW_FILE}" NAME)
if(DEFINED WORKFLOW_KIND AND NOT WORKFLOW_KIND STREQUAL "")
  set(_workflow_kind "${WORKFLOW_KIND}")
elseif(_workflow_name STREQUAL "browser.yml")
  set(_workflow_kind "browser")
else()
  set(_workflow_kind "native")
endif()

set(_expected_events [=[on:
  pull_request:
  push:
    branches: [main]
  workflow_dispatch:
  merge_group:
    types: [checks_requested]]=])
set(_expected_checkout [=[      - name: Check out source
        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
          submodules: false]=])

if(_workflow_kind STREQUAL "native")
  set(_expected_name "Native validation")
  set(_after_events_marker "\n\nconcurrency:")
  set(_expected_workflow [=[name: Native validation

on:
  pull_request:
  push:
    branches: [main]
  workflow_dispatch:
  merge_group:
    types: [checks_requested]

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  native:
    name: macOS arm64 native checks
    runs-on: macos-15
    timeout-minutes: 50
    permissions:
      contents: read
    steps:
      - name: Check out source
        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
          submodules: false
      - name: Verify the public planning boundary
        run: python3 scripts/check-public-boundary.py tree HEAD
      - name: Preflight PAL checks
        run: |
          bash -n scripts/check-macos-player-pal.sh scripts/check-macos-player.sh
          /usr/bin/ruby tests/installed-macos-host/check_replay_workflow.rb .github/workflows/native.yml
          ./scripts/check-macos-player-pal.sh --docs
          ./scripts/check-macos-player.sh --docs
      - name: Record source and workflow identity
        run: |
          test -n "${GITHUB_SHA:-}"
          test -n "${GITHUB_REF:-}"
          test -n "${GITHUB_WORKFLOW_REF:-}"
          printf 'source_sha=%s\nsource_ref=%s\nworkflow_ref=%s\n' "$GITHUB_SHA" "$GITHUB_REF" "$GITHUB_WORKFLOW_REF"
      - name: Run canonical checks
        run: ./scripts/check.sh

      - name: Build and verify the macOS player package
        run: |
          ./scripts/check-macos-player.sh --build
          ./scripts/check-macos-player.sh --package --skip-launch
          bash tests/installed-macos-host/check-product-archive-controls.sh
          ./scripts/check-macos-player.sh --tests 'product_bundle_boundary|product_bundle_boundary_controls'
          ./scripts/check-macos-player.sh --docs

      - name: Repeat the DMG audio check
        run: ./scripts/check-macos-player.sh --tests '^host_dmg_audio$' --repeat 100

      - name: Build the experimental NES replay host
        run: LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --build

      - name: Replay generated NROM and retain failure diagnostics
        id: phase14_replay
        env:
          GITHUB_TOKEN: ${{ github.token }}
        run: |
          set -euo pipefail
          report_root=$(mktemp -d "${RUNNER_TEMP:-/tmp}/libfuturo-replay.XXXXXX")
          chmod 700 "$report_root"
          diagnostics_dir="$report_root/replay.diagnostics"
          cleanup_report_root() {
            status=$?
            trap - EXIT
            if [[ -d "$report_root" ]]; then
              if [[ -d "$diagnostics_dir" && ! -L "$diagnostics_dir" ]]; then
                find "$report_root" -mindepth 1 -maxdepth 1 \
                  ! -name replay.diagnostics -exec rm -rf -- {} + || status=1
              else
                rm -rf -- "$report_root" || status=1
              fi
            fi
            exit "$status"
          }
          trap cleanup_report_root EXIT
          echo "diagnostics_dir=$diagnostics_dir" >> "$GITHUB_OUTPUT"
          replay_status=0
          LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --replay "$report_root/replay.json" || replay_status=$?
          verify_status=0
          python3 -B tests/installed-macos-host/replay_evidence.py verify "$report_root/replay.json" --expect-app-checkpoints 3 --require-fixed-consumer || verify_status=$?
          if [[ "$replay_status" -ne 0 || "$verify_status" -ne 0 ]]; then
            exit 1
          fi

      - name: Upload failed replay diagnostics
        if: ${{ failure() && steps.phase14_replay.outcome == 'failure' }}
        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
        with:
          name: macos-player-replay-diagnostics
          path: ${{ steps.phase14_replay.outputs.diagnostics_dir }}
          if-no-files-found: error
          retention-days: 3

      - name: Qualify the PAL host product
        run: |
          ./scripts/check-macos-player-pal.sh --prepare-ci
          ./scripts/check-macos-player-pal.sh --relocated-tests '^(pal_product_bundle_boundary|pal_product_launch_smoke|host_pal_session|host_pal_timing|host_audio_pal|host_display|host_pal_controls|host_pal_view|native_lifecycle)$'
          ./scripts/check-macos-player-pal.sh --docs
]=])
elseif(_workflow_kind STREQUAL "browser")
  set(_expected_name "Browser qualification")
  set(_after_events_marker "\n\njobs:")
  set(_expected_workflow [=[name: Browser qualification

on:
  pull_request:
  push:
    branches: [main]
  workflow_dispatch:
  merge_group:
    types: [checks_requested]

jobs:
  browser:
    name: Linux browser qualification
    runs-on: ubuntu-24.04
    timeout-minutes: 20
    permissions:
      contents: read
    steps:
      - name: Check out source
        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
          submodules: false
      - name: Run canonical browser qualification
        run: ./scripts/check-browser-package.sh
]=])
else()
  message(FATAL_ERROR "workflow contract: unsupported workflow kind '${_workflow_kind}'")
endif()

file(READ "${WORKFLOW_FILE}" _workflow_content)
string(FIND "${_workflow_content}" "\non:\n" _on_marker)
if(_on_marker EQUAL -1)
  if(_workflow_content MATCHES "(^|\n)on:[ \t]*(push|pull_request|workflow_dispatch|merge_group)(\n|$)")
    message(FATAL_ERROR "workflow contract: unexpected trigger syntax; only the authored recurring event block is allowed")
  endif()
  message(FATAL_ERROR "workflow contract: missing literal recurring trigger block")
endif()
math(EXPR _on_start "${_on_marker} + 1")
string(SUBSTRING "${_workflow_content}" ${_on_start} -1 _after_on)
string(FIND "${_after_on}" "${_after_events_marker}" _events_end)
if(_events_end EQUAL -1)
  message(FATAL_ERROR "workflow contract: unexpected trigger syntax or unsupported top-level key")
endif()
string(SUBSTRING "${_after_on}" 0 ${_events_end} _actual_events)
if(NOT "${_actual_events}" STREQUAL "${_expected_events}")
  message(FATAL_ERROR
    "workflow contract: unexpected trigger or trigger filter; expected exactly pull_request, main push, workflow_dispatch, and merge_group checks_requested")
endif()

if(NOT "${_workflow_content}" STREQUAL "${_expected_workflow}")
  message(FATAL_ERROR
    "workflow contract: authored ${_workflow_kind} workflow differs from the reviewed least-privilege, unconditional canonical contract")
endif()

if(_workflow_kind STREQUAL "native")
  message(STATUS "workflow contract: recurring macos-15 arm64 job, read-only checkout, PAL product tests, and source identity verified")
else()
  message(STATUS "workflow contract: recurring ubuntu-24.04 browser job, read-only checkout, and canonical browser package command verified")
endif()
