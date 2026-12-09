---
phase: 15-local-player-diagnostics
plan: "03"
subsystem: test-evidence-oracle
tags: [python, unittest, diagnostics, privacy, cmake, verification]

requires:
  - phase: 15-local-player-diagnostics
    plan: "01"
    provides: bounded diagnostics writer, manifest/summary/events/frame emission, three bundle shapes
provides:
  - diagnostics bundle verifier (verify_bundle + verify CLI) over the writer's manifest, summary, event/frame records, bounds, modes, and complete-vs-interrupted distinction
  - redaction/sentinel scanner rejecting content filenames/paths, home paths, credentials, machine identifiers, ANSI, control characters, and raw ROM/save bytes
  - diagnostics_evidence_contract CTest over 46 regression cases
affects: [15-04]

tech-stack:
  added: []
  patterns:
    - fail-closed Python evidence oracle mirroring an Objective-C writer contract
    - status-branched bundle shape (complete-with-frames / complete-zero-frames / interrupted-recording)

key-files:
  created:
    - tests/installed-macos-host/diagnostics_evidence.py
    - tests/installed-macos-host/test_diagnostics_evidence.py
  modified:
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "Branch the required file set on the manifest status plus INCOMPLETE/events.jsonl cross-checks, so a complete bundle with a marker and an interrupted bundle without one are both rejected."
  - "Mirror the writer's exact event-record contract (positive integer fields plus the fixed 11-value vocabulary) without replay lifecycle ordering, because a user session is arbitrary."
  - "Keep a self-contained PNG-reopen helper rather than importing the scenario-specific schema-2 replay report validator, which cannot describe an arbitrary user session."

patterns-established:
  - "Verifier accepts exactly the shapes LFHostDiagnostics can emit and rejects every other entry, mode, or field combination."

requirements-completed: [DIAG-01, DIAG-02, PRIV-01]

actuals:
  tokens: 12228
  tasks: 2
  commits: 2
  plan_head_before: 051dc272706339416541b3dc894f9fdc08b35f50
  plan_head_after: 9f9857b18cc0125c6f838a5ca7f114ff05b3cffa

coverage:
  - id: D1
    description: "The verifier accepts the writer's three bundle shapes (complete-with-frames, complete-zero-frames, interrupted-recording with a single tolerated trailing partial JSONL line) and enforces duration/event/frame/image/bytes, manifest schema/status/content identity, the fixed summary template in order, event/frame record shapes, PNG reopen/digest, and private modes."
    requirement: DIAG-01
    verification:
      - kind: unit
        ref: "python3 -B tests/installed-macos-host/test_diagnostics_evidence.py (46/46)"
        status: pass
      - kind: unit
        ref: "ctest --test-dir build/macos-player-nes -R '^diagnostics_evidence_contract$' --output-on-failure"
        status: pass
    human_judgment: false
  - id: D2
    description: "Any bundle leaking a content filename/path sentinel, absolute or home path, credential token, 12-digit/member/IP/MAC machine identifier, ANSI escape, control character, binary content, or raw ROM/save sentinel is rejected; the 64-hex digest is the only accepted content identity."
    requirement: PRIV-01
    verification:
      - kind: unit
        ref: "python3 -B tests/installed-macos-host/test_diagnostics_evidence.py (privacy and scanner cases)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Complete and interrupted captures are distinguished deterministically: a complete bundle with INCOMPLETE and an interrupted bundle without it are both rejected, while recording + INCOMPLETE + sidecar (with trailing-partial tolerance) is accepted."
    requirement: DIAG-02
    verification:
      - kind: unit
        ref: "python3 -B tests/installed-macos-host/test_diagnostics_evidence.py (Test 1 and Test 6 cases)"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-09
status: complete
---

# Phase 15 Plan 03: Diagnostics Bundle Verifier and Regression Contract Summary

**A stdlib-only Python oracle that accepts exactly the three diagnostics bundle shapes `LFHostDiagnostics` can emit and rejects every malformed, over-limit, non-private, foreign, or privacy-leaking variant, wired into the installed-host CTest suite as `diagnostics_evidence_contract`.**

## Performance

- **Duration:** not-measured (no start timestamp captured)
- **Tasks:** 2
- **Files modified:** 3
- **Measured commits:** 2 (`051dc27..9f9857b`)
- **Contract suite:** 46 tests in ~0.07 s

## Accomplishments

- Added `diagnostics_evidence.py` with `verify_bundle(root, *, content_sentinel=None)` and a `verify` CLI. It validates the manifest schema/status/content identity, the fixed `summary.txt` template in UI-SPEC order, the versioned event and frame records, all bounds, private ownership/mode invariants, PNG reopen + digest, and the complete-vs-interrupted distinction.
- Accepts the writer's three shapes: complete-with-frames (manifest + summary + events.json + frame_selection + frames), complete-zero-frames (manifest + summary + events.json, no frames/frame_selection, no-frames summary line), and interrupted/recording (manifest + INCOMPLETE + events.jsonl, optional already-written frames, no summary/events.json/frame_selection).
- Rejects content filename/path sentinels, absolute and home paths, credential tokens, unrelated machine identifiers, ANSI escapes, control characters, binary content, and raw ROM/save sentinels; only a lowercase 64-hex digest is accepted as content identity.
- Registered `diagnostics_evidence_contract` beside `replay_evidence_contract` under `BUILD_TESTING`, running the suite with `Python3_EXECUTABLE -B`.
- Added 46 regression cases that mutate one field or file mode at a time and prove each rejection is non-vacuous.

## Task Commits

1. **Task 1: verifier, bounds, redaction, CTest registration** - `c50acad` (feat)
2. **Task 2: regression contract tests** - `9f9857b` (test)

## Files Created/Modified

- `tests/installed-macos-host/diagnostics_evidence.py` - `verify_bundle`, bounds/schema constants, manifest/summary/event/frame validation, redaction/sentinel scanner, `verify` CLI.
- `tests/installed-macos-host/test_diagnostics_evidence.py` - 46-case unittest contract over the three golden shapes and each rejection class.
- `tests/installed-macos-host/CMakeLists.txt` - `diagnostics_evidence_contract` CTest registration.

## Decisions Made

- Branch the required-file set on manifest status, but cross-check the INCOMPLETE marker and `events.jsonl` presence, so inconsistent marker/status combinations fail in either direction.
- Event validation mirrors the writer's accepted contract exactly (exact keys, positive integer fields, fixed 11-value vocabulary) without imposing replay-style lifecycle ordering.
- The summary validator compares every fixed line against manifest-derived values instead of pattern-matching, so a missing or reordered line is rejected.

## Deviations from Plan

### [Adjustment] Manifest status vocabulary reconciled to the writer

- Plan text allowed a `write-failure` manifest status. `LFHostDiagnostics.finalizeFailure` never rewrites the status: a write-failure bundle retains `status: recording` plus `INCOMPLETE`, and published files are removed. The verifier therefore treats `recording`/`write-failure` as the interrupted branch and accepts `write-failure` only as a forward-compatible synonym; the golden interrupted fixture uses `recording`, matching actual writer output.

### [Adjustment] Total-bundle-byte check is defense-in-depth

- With per-file bounds capped at 6 frames x 2 MiB plus a 512 KiB events doc, a conforming bundle cannot reach the 16 MiB total bound. The check remains enforced; the test proves it fires by temporarily lowering the module constant rather than fabricating an otherwise-valid over-limit bundle.

### [Adjustment] CTest registered under BUILD_TESTING, not the experimental-only block

- The plan said "beside `replay_evidence_contract`", which sits inside `if(LF_HOST_EXPERIMENTAL_NES)`. The pure-Python verifier has no NES dependency, so it is registered just outside that block under `BUILD_TESTING`, making the contract available in every configured installed-test build.

### [Adjustment] Task 2 marked `tdd="true"`

- Task 2 is itself the test contract rather than production behavior with a RED/GREEN cycle; the verifier from Task 1 was exercised directly by the new suite.

## Issues Encountered

- The existing `build/macos-player-nes` CMake tree needed a `cmake -S tests/installed-macos-host -B build/macos-player-nes` reconfigure before `diagnostics_evidence_contract` appeared. No product change.

## Known Stubs

None. The verifier is self-contained and stdlib-only; no dependency was added.

## Threat Flags

None. No new network, auth, or filesystem write surface was introduced; the module is a read-only validator over an already-written private bundle.

## Self-Check

- `tests/installed-macos-host/diagnostics_evidence.py` exists, `--help` exits 0.
- `tests/installed-macos-host/test_diagnostics_evidence.py` exists, 46/46 pass.
- `ctest -R '^diagnostics_evidence_contract$'` passes (1/1).
- Commits `c50acad` and `9f9857b` are ancestors of HEAD.

## Self-Check: PASSED

---
*Phase: 15-local-player-diagnostics*
*Completed: 2026-12-09*
