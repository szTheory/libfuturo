---
phase: 04-dmg-mbc5-battery-save-consumer-proof
plan: "03"
subsystem: testing
tags: [gabbaboy, mbc5, installed-consumer, evidence-validation]
requires:
  - phase: 04-dmg-mbc5-battery-save-consumer-proof
    provides: MBC5 media copy/import and host-owned save/restart source consumer
provides:
  - Five installed MBC5 consumer cases and a short relocated preflight
  - Identity-bound MBC5 evidence validation and negative controls
affects: [gabbaboy-save, installed-consumer, phase-04-04]
actuals:
  tasks: 2
  commits: 9
tech-stack:
  added: []
  patterns:
    - Per-process isolation denies checkout/build access without changing live permissions.
    - Canonical source evidence inventory is checked against the validator inventory.
key-files:
  created: []
  modified: [scripts/check.sh, tests/gabbaboy_result_controls.cmake, tests/installed-consumer/CMakeLists.txt, tests/installed-consumer/relocate-gabbaboy.sh, cmake/ExpectGabbaBoySaveRestart.cmake, cmake/ValidateGabbaBoyResults.cmake]
key-decisions:
  - Keep sandbox application fail-closed; do not retry on this host or weaken isolation.
  - Keep v1.3 commits scoped to MBC5 qualification and preserve unrelated dirty changes.
requirements-completed: []
coverage:
  - id: D1
    description: Relocated installed MBC5 save behavior uses moved artifacts with checkout/build reads denied.
    requirement: CONS-04
    verification:
      - kind: integration
        ref: bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5
        status: blocked
    human_judgment: false
    rationale: The maintainer MacBook Pro run reached downstream compilation and exposed missing staged MBC5 headers. The copy list and provenance are fixed; the managed runner cannot apply nested Seatbelt, so a corrected MacBook Pro run is still needed.
  - id: D2
    description: Required MBC5 evidence and producer inventory fail closed on missing or mismatched rows.
    requirement: CONS-04
    verification:
      - kind: integration
        ref: cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake
        status: pass
    human_judgment: false
duration: 31m
completed: 2026-11-14
status: halted
plan_head_before: d2d1c4f1e52b11006185787d60f85099c1ff97d0
plan_head_after: 590ade0
commits: 9
---

# Phase 04 Plan 03: Relocated MBC5 consumer and evidence validation

**The relocated MBC5 cases and evidence controls are implemented. Source-side checks pass; installed runtime verification awaits a corrected MacBook Pro preflight.**

## Accomplishments

- Registered five installed MBC5 cases for media, refusals, save/restart, malformed envelopes, and independent oracle controls.
- Added `--preflight-mbc5` to stage and probe the relocated consumer before the full route.
- Added identity-bound source and installed report fields, exact result-row validation, and negative controls.
- Fixed canonical source report wiring and the source result inventory. The control also ignores comments and here-document text while checking active producer rows.
- Kept all isolation checks process-scoped; no live checkout or build permissions changed.

## Checks

- In the isolated implementation clone, the source route passed 17/17 `gabbaboy_source_*` CTests. This did not qualify the relocated installed consumer.
- The command cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake passed in the implementation clone and again after the changes were integrated into the shared worktree. Missing, failed, skipped, duplicate, and mismatched report evidence was rejected by the negative controls.
- bash -n scripts/check.sh, sh -n tests/installed-consumer/relocate-gabbaboy.sh, and scoped git diff --check passed after integration.
- An earlier managed-runner attempt stopped when nested `/usr/bin/sandbox-exec` returned `sandbox_apply: Operation not permitted`. The maintainer's later MacBook Pro run reached the isolated downstream configure/build and exposed a missing `gabbaboy_mbc5_fixture.h` include before any CTest ran.
- The relocation copy list now stages both MBC5 fixture/oracle headers, validates their presence, and hashes the actual MBC5 fixture header for report provenance. The validator and result controls bind that same header. These changes are in commits `2fa82cf` and `590ade0`.
- The report controls passed after the provenance correction. A corrected preflight attempt from the managed runner again stopped at its nested Seatbelt restriction before downstream configure/build; the corrected MacBook Pro preflight is still pending. No installed CTest ran and no checkout/build permission changed.
- The shared worktree’s unrelated dirty CGB and browser-host experiments were preserved and were not included in the nine scoped v1.3 code commits.
- The maintainer's fresh preflight exposed a compile error before the sandbox step: the shared MBC1 extent alias was declared below a static initializer that used it. The alias definitions were moved before first use in commit `609891c`.
- A direct generated-object compile reproduced the undeclared identifier before the fix and passed after it. The preflight now performs this object-only compile before building dependencies; the source consumer target then built successfully. The route still stopped at the Seatbelt gate, before installed tests.

## Scoped code commits

- `0af5745` — add relocated MBC5 consumer preflight
- `195b0da` — require identity-bound MBC5 evidence
- `a0645e8` — wire canonical MBC5 report
- `4dd5926` — validate canonical source route inventory
- `325b324` — harden producer inventory control
- `5614048` — ignore comments in producer inventory scan
- `609891c` — fix extent alias order and compile the source consumer before dependencies
- `2fa82cf` — stage and bind the MBC5 fixture source
- `590ade0` — check staged MBC5 headers before downstream configure/build

## Files Created/Modified

- `scripts/check.sh` — canonical source evidence producer and installed report marker discovery
- `tests/gabbaboy_result_controls.cmake` — source inventory and report negative controls
- `tests/installed-consumer/CMakeLists.txt` — installed MBC5 test registration
- `tests/installed-consumer/relocate-gabbaboy.sh` — relocated MBC5 preflight and report production
- `cmake/ExpectGabbaBoySaveRestart.cmake` — stable save/restart marker
- `cmake/ValidateGabbaBoyResults.cmake` — required identity and route evidence checks

## Open gate

CONS-04 remains unverified at the installed boundary. Run `sh tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5` on the maintainer MacBook Pro, where the previous run reached downstream compilation. The preflight compiles the source consumer object first and checks staged MBC5 headers before downstream configuration. If the corrected route passes, continue Phase 4 with Plan 04-04. Do not replace the isolation check with permission changes or a weaker probe.

The source-code review is closed with no remaining findings; see [04-REVIEW.md](04-REVIEW.md). This plan is **halted**, not complete, until the installed route passes.

## Self-Check: PASS

- Summary records the nine scoped code commits and the unresolved installed runtime gate.
- Referenced implementation files and review artifact exist.
