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
  commits: 12
tech-stack:
  added: []
  patterns:
    - Per-process isolation denies checkout/build access without changing live permissions.
    - Canonical source evidence inventory is checked against the validator inventory.
key-files:
  created: []
  modified: [scripts/check.sh, tests/gabbaboy_result_controls.cmake, tests/installed-consumer/CMakeLists.txt, tests/installed-consumer/relocate-gabbaboy.sh, cmake/ExpectGabbaBoySaveRestart.cmake, cmake/ValidateGabbaBoyResults.cmake]
key-decisions:
  - Keep sandbox application fail-closed; use a clean temporary clone when dirty shared consumer files would contaminate evidence.
  - Keep v1.3 commits scoped to MBC5 qualification and preserve unrelated dirty changes.
requirements-completed: [CONS-04]
coverage:
  - id: D1
    description: Relocated installed MBC5 save behavior uses moved artifacts with checkout/build reads denied.
    requirement: CONS-04
    verification:
      - kind: integration
        ref: bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5
        status: pass
      - kind: integration
        ref: bash tests/installed-consumer/relocate-gabbaboy.sh <configured-build-dir>
        status: pass
    human_judgment: false
    rationale: The exact committed source passed the relocated MBC5 preflight and full installed route from a clean temporary clone, with checkout and build reads denied.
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
status: complete
plan_head_before: d2d1c4f1e52b11006185787d60f85099c1ff97d0
plan_head_after: b3c09c4
commits: 12
---

# Phase 04 Plan 03: Relocated MBC5 consumer and evidence validation

**Source and relocated installed MBC5 consumers pass on the exact committed source.**

## Accomplishments

- Registered five installed MBC5 cases for media, refusals, save/restart, malformed envelopes, and independent oracle controls.
- Added `--preflight-mbc5` to stage and probe the relocated consumer before the full route.
- Added identity-bound source and installed report fields, exact result-row validation, and negative controls.
- Fixed canonical source report wiring and the source result inventory. The control also ignores comments and here-document text while checking active producer rows.
- Kept all isolation checks process-scoped; no live checkout or build permissions changed.

## Checks

- In clean clone `b3c09c4affb1d8bbb4ce27a487d56a3dda1bf086`, all 17 `gabbaboy_source_*` CTests passed (2.22 seconds total CTest time).
- The exact commit passed the relocated preflight and all 16 installed consumer CTests (4 seconds downstream stage). The report records `route_status=passed`, profile behavior revision 3, and checkout/build paths unavailable to the isolated consumer. Report SHA-256: `96e77198b6b504a05807a3f2210cbd83e0f8a7d33a0d642eb001c0e7424438aa`; source fingerprint: `sha256:211ab763ca655c19c534fc5e4726bd3fee6a94c9cc34c376aca745ea9e6acc75`.
- Result controls passed with `cmake -P` on `tests/gabbaboy_result_controls.cmake`. They reject missing, failed, skipped, duplicate, mismatched, and behavior-revision-2 evidence.
- The maintainer's earlier compile exposed the `GABBABOY_BATTERY_EXTENT` declaration order and then an omitted staged MBC5 fixture header. Commit `609891c` fixes compile order and adds a compile-first preflight; commits `2fa82cf` and `590ade0` stage and verify the fixture/oracle headers and bind the fixture provenance.
- The first clean-clone full route exposed CTest summary-format and MBC1 recovery-marker reporting gaps. `ee27c09` accepts both supported CTest summary strings, and `a0f7d95` emits the verified recovery markers.
- A final evidence review found the report producer and validator still labeled the profile behavior revision as 2 despite the committed profile and consumers requiring revision 3. Commit `b3c09c4` updates the source report, installed report, validator, and negative-control fixture; the focused controls and both source/installed routes then passed.
- The managed command runner cannot nest `sandbox-exec`; running the same exact-source checks with the existing process-only sandbox profile succeeded. No checkout/build permissions were changed.
- The shared worktree's dirty CGB and browser-host experiments remain preserved and were excluded from the exact-source clone, evidence fingerprint, and scoped commits.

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
- `ee27c09` — accept current CTest summary output
- `a0f7d95` — emit verified MBC1 recovery markers
- `b3c09c4` — bind GabbaBoy reports to behavior revision 3

## Files Created/Modified

- `scripts/check.sh` — canonical source evidence producer and installed report marker discovery
- `tests/gabbaboy_result_controls.cmake` — source inventory and report negative controls
- `tests/installed-consumer/CMakeLists.txt` — installed MBC5 test registration
- `tests/installed-consumer/relocate-gabbaboy.sh` — relocated MBC5 preflight and report production
- `cmake/ExpectGabbaBoySaveRestart.cmake` — stable save/restart marker
- `cmake/ValidateGabbaBoyResults.cmake` — required identity and route evidence checks

## Next plan

Plan 04-03 and CONS-04 are complete. Continue with Plan 04-04 for the final canonical `scripts/check.sh` route, sequential Muhtari API 8 regression, and documentation qualification. No CI topology change is justified without measured evidence.

The scoped code review and evidence follow-up are recorded in [04-REVIEW.md](04-REVIEW.md). The final phase-level compatibility and documentation requirements remain open until Plan 04-04 passes.

## Self-Check: PASS

- Summary records twelve scoped implementation commits and passing source/installed evidence for the exact source revision.
- Referenced implementation files and review artifact exist.
