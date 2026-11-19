---
phase: 03-a78-console-select
plan: "03"
subsystem: testing
tags: [A78, Muhtari, API-8, Select, SDK-docs]
requires:
  - phase: 03-02
    provides: API 7 NTSC Select contract and generated-guest SDK consumer proof
provides:
  - API 8 NTSC and PAL Select refusal and pending-input preservation checks
  - SDK profile guide and executable example aligned with the API 7 NTSC Select mask
affects: [REG-01, DOC-02, "Phase 3 plan 04"]
actuals:
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns:
    - Profile regression tests submit a supported input, reject Select, then verify the pending input was sampled
key-files:
  created: []
  modified:
    - tests/installed-consumer/muhtari_snapshot.c
    - tests/installed-consumer/muhtari_pal.c
    - docs/muhtari-profile.md
    - cmake/ValidateMuhtariDocs.cmake
    - examples/muhtari/main.c
key-decisions:
  - API 8 NTSC's selected battery-diagnostic configuration advertises input mask 0xF1; API 8 PAL keeps 0xF1F1.
  - Keep Select limited to normal API 7 NTSC and document the distinct diagnostic, PAL and API 8 masks.
patterns-established:
  - Check rejected input on a loaded profile and verify an earlier valid packet survives to guest sampling.
requirements-completed: []
coverage:
  - id: D1
    description: API 8 NTSC diagnostic and PAL profiles omit Select, reject it on loaded sessions and preserve prior valid input.
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus profile"
        status: pass
    human_judgment: false
  - id: D2
    description: The SDK guide, contract validator and API 7 example agree on the normal NTSC input mask and Select scope.
    verification:
      - kind: unit
        ref: "cmake -P cmake/CheckContract.cmake"
        status: pass
      - kind: integration
        ref: "cmake --build build/macos-player-sdk --target muhtari_host --parallel 2; ctest --test-dir build/macos-player-sdk --no-tests=error --output-on-failure -R '^muhtari_example$'"
        status: pass
    human_judgment: false
duration: "8m"
completed: 2026-11-19
status: complete
---

# Phase 3 Plan 03 Summary

**API 8 NTSC and PAL refuse Select while the SDK guide and example describe the normal API 7 NTSC contract.**

## Accomplishments

- API 8 NTSC diagnostic advertises `0xF1`, and API 8 PAL retains `0xF1F1`; both omit Select and reject it on a loaded instance. Each test verifies that a prior valid input survives the rejected submission and is sampled on the next advance.
- Updated the SDK guide and validator to identify Select as bit `0x00020000`, sample it at the next positive guest advance, and limit it to the normal API 7 NTSC configuration.
- Updated the API 7 example's expected profile mask to `0x3F3F3`, retaining its existing input sequence.

## Verification

- `./scripts/check-muhtari-api8.sh --focus profile` — passed all three focused registrations: NTSC profile, PAL profile and API 8 package modes. The focused run used pinned production dependencies.
- `cmake -P cmake/CheckContract.cmake` — passed SDK contract traceability, API 8 profile documentation and PAL documentation checks.
- `cmake --build build/macos-player-sdk --target muhtari_host --parallel 2` — passed.
- `ctest --test-dir build/macos-player-sdk --no-tests=error --output-on-failure -R '^muhtari_example$'` — passed.
- `git diff --check` on the Plan 03 files — passed.

## Deviations and Issues

- The first API 8 assertion assumed a `0xF1F1` NTSC mask. The existing API 8 NTSC consumer selects its battery-diagnostic configuration, whose actual mask is `0xF1`; corrected the check and documentation to describe that configuration accurately. The focused script passed after correction.
- The first PAL continuation run carried the deliberately valid test input into later checks. Explicitly released that input after verifying it survived Select refusal; the full focused API 8 route then passed.
- No commit was made because the same product and planning files contain unrelated pre-existing edits from other workstreams. Plan-owned changes and this summary remain in the shared worktree.

## Next Plan

Plan 04 implements the session-owned pulse and native Game menu action, then runs the host-level and canonical regression checks.
