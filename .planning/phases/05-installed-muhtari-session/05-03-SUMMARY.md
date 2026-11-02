---
phase: 05-installed-muhtari-session
plan: "03"
subsystem: packaging-and-contract
tags: [cmake, c17, installed-consumer, muhtari, index8, cadence]
requires:
  - phase: 05-installed-muhtari-session
    provides: [installed Muhtari session, independent oracle, refusal and boundary controls]
provides:
  - Fresh default-off installed SDK consumer and exact source-override rejection control
  - Public Muhtari host example exercised with the owned generated A78 diagnostic
  - Aligned INDEX8, rational cadence, startup progress, package, and evidence documentation
affects: [Phase 6 durable Muhtari progress, public C SDK consumers]
plan_head_before: 665628c3c98dfbe97369a8eb99c1c306ec4b85f1
plan_head_after: 3f37d57bf98fe085692a521274004d23a72d26b3
commits: 3
actuals:
  tokens: 15144
  tasks: 3
  commits: 3
tech-stack:
  added: []
  patterns:
    - Fresh default-off configure, install, and unsanitized public consumer
    - Owned fixture emitter plus exact byte-count, digest, and provenance smoke check
    - Contract traceability from shared declarations to profile and consumer assertions
key-files:
  created:
    - cmake/ExpectMuhtariPackage.cmake
    - cmake/ExpectMuhtariExample.cmake
    - examples/muhtari/main.c
    - tests/installed-consumer/muhtari_disabled.c
  modified:
    - CMakeLists.txt
    - scripts/check.sh
    - docs/contract.md
    - docs/muhtari-profile.md
    - docs/development.md
    - tests/conformance.c
key-decisions:
  - Keep the pinned MIT battery diagnostic as a Phase 6 reference only; its pin and manifest digest are not runtime or joystick-response evidence.
requirements-completed: [CONS-03, CORE-09, REAL-03, CORE-10]
coverage:
  - id: CONS-03
    description: The default installed SDK works without Muhtari artifacts or link requirements, and an enabled source-directory override is rejected by the intended gate.
    requirement: CONS-03
    verification:
      - kind: integration
        ref: build/check/ctest-results.junit.xml#muhtari_package_modes
        status: pass
      - kind: integration
        ref: build/check/verification-identity.txt#run_id=libfuturo-relocate.wijgAS
        status: pass
    human_judgment: false
  - id: CORE-09
    description: Shared profile-format and cadence declarations match the selected profiles and public assertions.
    requirement: CORE-09
    verification:
      - kind: integration
        ref: build/check/ctest-results.junit.xml#conformance
        status: pass
      - kind: integration
        ref: build/check/ctest-results.junit.xml#contract_traceability
        status: pass
      - kind: integration
        ref: build/check/ctest-results.junit.xml#muhtari_session
        status: pass
    human_judgment: false
  - id: REAL-03
    description: The pinned Muhtari core runs through relocated public artifacts and the public C example uses its declared metadata and output bounds.
    requirement: REAL-03
    verification:
      - kind: integration
        ref: build/check/required-results.tsv#installed_muhtari_session
        status: pass
      - kind: integration
        ref: build/check/ctest-results.junit.xml#muhtari_example
        status: pass
    human_judgment: false
  - id: CORE-10
    description: The selected profile preserves expected output and state across tested refusal, boundary, ownership, and cleanup cases.
    requirement: CORE-10
    verification:
      - kind: integration
        ref: build/check/ctest-results.junit.xml#muhtari_load_refusals
        status: pass
      - kind: integration
        ref: build/check/ctest-results.junit.xml#muhtari_frame_boundaries
        status: pass
      - kind: integration
        ref: build/check/ctest-results.junit.xml#muhtari_guest_limit
        status: pass
      - kind: integration
        ref: build/check/required-results.tsv#installed_muhtari_session
        status: pass
    human_judgment: false
metrics:
  duration: 24min
  completed: 2026-11-02
status: complete
---

# Phase 05 Plan 03: Default-off Muhtari consumer and aligned public contract Summary

**A fresh default-off SDK consumer, a fixture-driven public Muhtari example, and executable INDEX8/cadence traceability complete the Phase 5 integration.**

## Performance

- **Duration:** about 24 minutes
- **Started:** 2026-11-02T19:03:34Z (nearest saved execution boundary)
- **Completed:** 2026-11-02T19:28:07Z
- **Tasks:** 3
- **Files modified:** 14

## Accomplishments

- A fresh configure with Muhtari omitted installs the base SDK; a separate unsanitized consumer verifies the base profile works and Muhtari targets, headers, archives, package files, and link requirements are absent. The enabled source-directory override control fails with the exact acquisition-gate diagnostic.
- `muhtari_host` reads a caller-selected A78 path within the profile size bound, queries profile and capability metadata, loads and releases host-owned bytes, submits both joystick ports, and checks the 54-sample startup interval plus the 801-sample steady interval with guarded INDEX8 and audio buffers. The smoke test verifies the owned fixture's 16,512-byte size, SHA-256, and Apache-2.0 generator provenance before running it.
- The shared contract now defines raw INDEX8 bytes, exact steady cadence, 0/0 undeclared cadence, and completed frame intervals with a possible partial startup call. Conformance preserves synthetic/Nesturbator formats and asserts their existing 0/0 cadence. README, profile, development, traceability, and the rolling product roadmap now reflect delivered evidence and limits.
- The final canonical run passed all 28 required CTests and all 31 required result rows. The required-result validator kept the hosted current-profile row separate as unsupported.

## Evidence Identity

- Run ID: `libfuturo-relocate.wijgAS`.
- Relative records: `build/check/verification-identity.txt`, `build/check/required-results.tsv`, `build/check/ctest-results.junit.xml`, `build/check/ctest-output.log`, and `build/check/relocation-reports/relocate-libfuturo-relocate.wijgAS.txt`.
- The run recorded source commit `55c2a35f5da77a3f79f4198fcc8013827db6bae4` with `source_worktree=dirty`; Task 3's working-tree contents were included in that run and then committed unchanged as `3f37d57`.
- Exact dependency pins: Nesturbator `2338608ab184f040620a30d17756f5e06a42d4e3`; Muhtari `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.
- Owned fixture: 16,512 bytes, SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`; project-authored C17 generator, Apache-2.0.
- Relocated installed artifacts: `lib/liblibfuturo.a` SHA-256 `e79c568ef41a82d6ab0a3fd28bacc4af8b03e99ae5a4984539323e2795ea6dca`; `lib/libmuhtari.a` SHA-256 `a617deac0daa28fdb6ec6cdf8cc2979067d02083e06a356d9655037272ce18e6`; `lib/libnesturbator.a` SHA-256 `29613640e1806a283b246184450b7e308a9280e2338e8f91c4c1733477f4b4a0`.
- Installed Muhtari session executable SHA-256: `40a8481f731b588ba9952620a5b932448e3f268e577c28ac3b9d9f75a41e5e60`.
- `muhtari_package_modes` measured the fresh default-off route at 6 seconds and the exact override rejection at 5 seconds. The canonical CTest suite took 87 seconds and relocation took 28 seconds on the selected local macOS 26.6.2 arm64 profile with Apple clang 21.0.0, CMake 4.4.3, and CTest 4.4.3.

## Task Commits

1. **Task 1: Consume a fresh default-off installed SDK and reject an override** — `a43d581` (`test`).
2. **Task 2: Run a public Muhtari example on the owned diagnostic** — `55c2a35` (`feat`).
3. **Task 3: Reconcile the shared contract and final reproduction evidence** — `3f37d57` (`test`).

The three-commit count and plan HEADs above were measured from `.git/gsd-plan-head-before-05-03` through Task 3. The final GSD metadata commit is handled after summary/state updates.

## Files Created/Modified

- `cmake/ExpectMuhtariPackage.cmake` — fresh default-off configure/install consumer and exact source-override control.
- `tests/installed-consumer/muhtari_disabled.c` — public base-profile and unknown optional-profile assertions.
- `tests/installed-consumer/CMakeLists.txt` — minimal package-only downstream consumer mode.
- `cmake/ExpectMuhtariExample.cmake` — owned fixture provenance/digest check and public example smoke route.
- `examples/muhtari/main.c` — public metadata, input, bounded A/V, host ownership, and cleanup example.
- `CMakeLists.txt`, `scripts/check.sh` — required CTest, target, and marker registration.
- `docs/muhtari-profile.md` — refusal, boundary, optional package, example, and evidence postconditions.
- `docs/contract.md` — shared raw INDEX8, cadence, startup-progress, and compatibility wording with preserved LC IDs.
- `tests/conformance.c`, `cmake/CheckContract.cmake` — existing-profile 0/0 and format assertions plus Muhtari traceability.
- `docs/development.md`, `README.md` — current prerequisites, routes, report locations, and qualification limits.
- `.planning/PRODUCT-ROADMAP.md` — Phase 5 delivered and Phase 6 retained as the immediate approved work boundary.

## Decisions Made

- No new product-scope decision was introduced. D-11/D-12 remain enforced by the default-off package and source-override controls; D-09 remains raw INDEX8; D-13's MIT battery diagnostic remains a Phase 6 reference only.
- No native tick count is synthesized from frame cadence. The selected Muhtari source provides completed frame-interval and startup-count evidence only.

## TDD Gate Compliance

Plan 05-02 had already established the default-off underlying SDK behavior, Muhtari session semantics, and public failure postconditions. Tasks 1 and 2 therefore added characterization/package/example routes around behavior that already passed rather than regressing working behavior to manufacture a RED result. The new public example was built and then exercised through the exact owned fixture smoke route. The deliberate source-override control is a negative control for the existing acquisition gate, not a simulated product regression.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Corrected the default-off archive path in the new package control.**
- **Found during:** Task 1
- **Issue:** The initial control expected `lib/libfuturo.a`, while the actual exported static archive is named `lib/liblibfuturo.a` because the CMake target itself is named `libfuturo`.
- **Fix:** Changed the asserted path to the actual archive name reported by the project install rules.
- **Files modified:** `cmake/ExpectMuhtariPackage.cmake`
- **Verification:** The focused `muhtari_package_modes` CTest passed, then the canonical run passed it again.
- **Committed in:** `a43d581`.

**Total deviations:** 1 auto-fixed blocking test-harness assumption. No product scope or dependency changes.

## Threat Flags

| Flag | File | Description |
|---|---|---|
| `threat_flag: host-file-read` | `examples/muhtari/main.c` | The standalone example reads only the caller-selected path and enforces the advertised profile content limit; file access remains ordinary host-process behavior and is not sandboxed. |

## Issues Encountered

- The sandbox denied GSD staging because it could not create `.git/index.lock`. The parent completed each of the three scoped GSD task commits. No Git metadata was edited directly.
- GSD's executor instructions provide a plan-head marker creation/read path but no supported marker cleanup command was found. `.git/gsd-plan-head-before-05-03` remains for parent-managed cleanup after metadata is complete.

## User Setup Required

None. No user-run verification is needed for this plan.

## Next Phase Readiness

Phase 5's three plans are complete. Phase 6 has not started. Its separate owned MIT battery diagnostic is recorded at upstream commit `4642ded6d026f456acf798a43efb081b76987018`, with manifest SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`; that source/manifest reference is not execution evidence and does not show joystick response. Hosted CI, hardware, browser, other-target qualification, publication, sibling-repository operations, and software release `0.1.0` remain outside this work.

## Self-Check: PASSED

- `05-03-SUMMARY.md` exists at the required phase path.
- Task commits `a43d581`, `55c2a35`, and `3f37d57` are ancestors of plan HEAD `3f37d57`.
- `commits: 3`, `plan_head_before`, and `plan_head_after` were measured from the run-scoped ledger.

---
*Phase: 05-installed-muhtari-session*
*Completed: 2026-11-02*
