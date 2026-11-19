---
phase: 03-a78-console-select
plan: "02"
subsystem: api
tags: [A78, Muhtari, API-7, Select, installed-consumer]
requires:
  - phase: 03-01
    provides: Exact pinned-core generated-guest Select gate
provides:
  - Public API 7 NTSC Select bit and guest switch mapping
  - Source and relocated installed-consumer high/low/high evidence
  - Diagnostic and default-off Select refusal evidence
affects: [INPUT-02, ADAPT-01, VERIFY-02, REG-01, "Phase 3 plan 04"]
actuals:
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns:
    - Profile/configuration-aware input mask shared by metadata and validation
    - Relocated public consumer marker required alongside the existing session result
key-files:
  created: []
  modified:
    - include/libfuturo/libfuturo.h
    - src/muhtari_adapter.c
    - tests/installed-consumer/muhtari_session.c
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh
    - cmake/ExpectMuhtariOracleFailure.cmake
    - cmake/ExpectMuhtariPackage.cmake
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
key-decisions:
  - Keep Select bit 0x00020000 in the existing input layout and enable it only for normal API 7 NTSC.
  - Preserve API 7 PAL's existing unknown-profile response without creating an API 7 PAL profile.
patterns-established:
  - Bind the installed marker to moved consumer execution and reject results without the Select observation.
requirements-completed: [INPUT-02, ADAPT-01, VERIFY-02]
coverage:
  - id: D1
    description: Normal API 7 NTSC advertises Select and the public source consumer measures high/low/high from the generated guest.
    requirement: VERIFY-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/macos-player-sdk --no-tests=error --output-on-failure --verbose -R '^muhtari_(session|frame_boundaries|oracle_negative_control)$'"
        status: pass
    human_judgment: false
  - id: D2
    description: The relocated installed consumer measures the same guest result and required-result controls reject missing Select evidence.
    requirement: VERIFY-02
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session"
        status: pass
      - kind: unit
        ref: "ctest --test-dir build/check --no-tests=error --output-on-failure --verbose -R '^(muhtari_package_modes|required_result_controls)$'"
        status: pass
    human_judgment: false
  - id: D3
    description: The API 7 diagnostic and default-off routes reject Select and the unavailable API 7 PAL behavior remains unchanged.
    requirement: REG-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/macos-player-sdk --no-tests=error --output-on-failure --verbose -R '^muhtari_(session|frame_boundaries|oracle_negative_control)$'"
        status: pass
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session"
        status: pass
    human_judgment: false
duration: "19m"
completed: 2026-11-19
status: complete
---

# Phase 3 Plan 02 Summary

**Public API 7 NTSC Select is proven through source and relocated installed consumers using the generated guest oracle.**

## Accomplishments

- Added the public Select bit and mapped it to Muhtari's console switch only for normal API 7 NTSC. The diagnostic configuration retains its mask and rejects Select without replacing valid pending input.
- The source consumer observed released/asserted/released Select from the generated guest. The relocated installed consumer emitted the same observation, bound to the moved executable and exact installed artifacts.
- Required-result controls reject missing Select evidence. Default-off package controls and the existing API 7 PAL lookup behavior remain intact.

## Verification

- Strict C17 syntax check of `src/muhtari_adapter.c` and `tests/installed-consumer/muhtari_session.c` — passed.
- `cmake --build build/macos-player-sdk --target muhtari_session --parallel 2` — passed.
- Focused source CTest group for session, frame boundaries and oracle negative controls — passed, including the Select and session markers.
- API 7 arm64 CMake configure for `build/check` — passed with the declared Muhtari and GabbaBoy pins.
- `sh tests/installed-consumer/relocate-consumer.sh --muhtari-session` — passed after the default sandbox blocked child sandbox setup; the same command succeeded in the authorized native execution context.
- Focused `muhtari_package_modes` and `required_result_controls` CTests — passed after adding the Select fixture/oracle to the package-mode temporary consumer and the explicit missing-observation control.

## Deviations and Issues

- The package-mode test initially omitted the new generated-fixture headers from its copied consumer source. Added them to the package-mode source list and reran the test successfully.
- API 7 PAL's existing unknown-profile lookup returns `LF_INVALID_ARGUMENT`; the regression check records that current behavior without creating an API 7 PAL profile.
- Product source files overlap with earlier shared-worktree edits, so no commit was made from this plan. The changes and evidence remain in the shared worktree and phase records.

## Next Plan

Plan 03 verifies API 8 NTSC/PAL Select refusal and aligns the SDK guide and example.
