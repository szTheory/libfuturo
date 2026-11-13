---
phase: 01-dmg-public-consumer-qualification
plan: "05"
subsystem: testing
tags: [cmake, ctest, gabbaboy, evidence, installed-consumer]

requires:
  - phase: 01-dmg-public-consumer-qualification
    provides: exact-source DMG adapter, source consumer, relocated package and package-mode controls
provides:
  - Canonical required-result wiring for GabbaBoy source and relocated installed routes
  - Fail-closed paired evidence validation for source identity, fixture, profile, build and artifacts
  - Negative controls for missing, false, duplicate, substituted and contradictory evidence
affects: [01-06-PLAN.md, canonical-check, gabbaboy-profile]

actuals:
  tokens: 19668
  tasks: 2
  commits: 1

tech-stack:
  added: []
  patterns:
    - Capture the LibFuturo commit and source fingerprint before configure/build; propagate them into child qualification and reject source drift.
    - Verify source and installed artifacts against their own retained hashes, then pair their shared profile and build identity.
    - Parse installed package-resolution records as one exact, unique key/value set.

key-files:
  created:
    - cmake/ValidateGabbaBoyResults.cmake
    - tests/gabbaboy_result_controls.cmake
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-REVIEW.md
  modified:
    - CMakeLists.txt
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - tests/installed-consumer/relocate-gabbaboy.sh

key-decisions:
  - "The canonical route explicitly enables GabbaBoy and requires both source and installed evidence without changing workflow job topology."
  - "Do not compare source and installed static archive bytes: CMake runs ranlib during install. Verify each archived artifact against its route-local hash and pair the exact source/profile/build identity."
  - "The full canonical compatibility and API 8 runs remain in Plan 06; Plan 05 uses focused proof to avoid repeating the expensive route."

patterns-established:
  - "Installed route evidence retains CTest inventory, JUnit, log, process facts, package resolution, package configs, archives and consumers with SHA-256 rows."
  - "A valid positive control covers the install-time archive reindex; adversarial controls require rejection for the intended defect."

requirements-completed: [CI-01, CONS-01, COMPAT-01]
coverage:
  - id: D1
    description: "The canonical check requires the source and relocated installed GabbaBoy route through the existing required-result manifest."
    requirement: CI-01
    verification:
      - kind: unit
        ref: "ctest --test-dir build/gabbaboy -R '^required_result_controls$' --output-on-failure --no-tests=error"
        status: pass
      - kind: other
        ref: "bash -n scripts/check.sh"
        status: pass
    human_judgment: false
  - id: D2
    description: "Paired route evidence binds the exact source, fixture, profile, target, build and each route's retained artifact hashes; malformed or contradictory proof is rejected."
    requirement: CONS-01
    verification:
      - kind: unit
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_result_controls$' --output-on-failure --no-tests=error"
        status: pass
      - kind: integration
        ref: "build/gabbaboy/source-route.report + build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.LyvdpTNe/installed-route.report; actual pair validator accepted"
        status: pass
      - kind: other
        ref: "CMake install-time ranlib reindex acceptance and duplicate package-resolution rejection controls"
        status: pass
    human_judgment: false
  - id: D3
    description: "The local source and relocated installed consumers preserve exact-source public behavior, while the default-off package and existing profiles remain the compatibility baseline."
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^(gabbaboy_feasibility|gabbaboy_source_session|gabbaboy_source_input_stop|gabbaboy_source_refusals|gabbaboy_source_boundaries|gabbaboy_source_oracle_controls|gabbaboy_cumulative_overflow|gabbaboy_installed_consumer)$' --output-on-failure --no-tests=error"
        status: pass
      - kind: other
        ref: ".planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-REVIEW.md"
        status: pass
    human_judgment: false

duration: 67min
completed: 2026-11-12
status: complete
---

# Phase 01, Plan 05 Summary

**The existing canonical result path now requires source and relocated installed GabbaBoy evidence bound to the tested source identity and route-local artifacts.**

## Performance

- **Duration:** about 67 minutes
- **Started:** 2026-11-12T16:28:16Z (the Plan 04 state handoff)
- **Completed:** 2026-11-12T17:35:00Z
- **Tasks:** 2
- **Source files changed:** 6
- **Focused validator controls:** 2/2 CTests passed in 2.36 seconds
- **Source and installed routes:** 8/8 CTests passed in 11.36 seconds on local macOS arm64
- **Canonical compatibility route:** deferred to Plan 06 as planned

## Accomplishments

- Enabled the exact GabbaBoy v0.3.0 source probe, source consumer, relocated installed consumer, package controls and result controls in the existing canonical route and exact inventories. No hosted workflow job or dependency was added.
- Added a paired validator that rejects missing, failed, skipped, timed out, cancelled, malformed, duplicate, substituted and mismatched evidence. It verifies retained route-local artifact hashes, actual CTest/JUnit execution, consumer markers and exact package-resolution records.
- Captured the LibFuturo commit and worktree fingerprint before configure/build, passed that identity into CTest, and reject source drift both during the installed route and before canonical result acceptance.
- Preserved the real install behavior: CMake runs `ranlib` on copied static archives, so source and installed archive bytes can legitimately differ. Each route’s own artifact hashes are verified; route identity and build ID are paired.
- Completed a standard code review. Two initial blockers—late source identity capture and contradictory duplicate package records—were fixed and re-reviewed clean. Controls cover both fixes and the install-time archive reindex.

## Task Commit

1. **Canonical source/installed result integration and controls** — `e3b06da` (`feat(gabbaboy): bind canonical source and installed evidence`)

**Plan metadata commit:** recorded separately after updating workstream state and roadmap.

## Local Evidence

The focused reports were created against source commit `7bba78f0620e3b480b797e34f64eccbbb8586dbb`, fingerprint `sha256:117fbe7734ddbacb82285e4ad98561509100a398b2107444ea270c9fef232a95`, and build ID `sha256:78e8857710a89fce4b10776240743836cdbd6bc43fb8262b792d0f26cac0162d`. The actual pair validator accepted the reports. The installed report SHA-256 is `8fec9d1213a5293cf1876235c40511a7047c8e22825f1290dcfa9cf8aacbfb1e`; the source report SHA-256 is `ae5e18236ffcf9b94f732afe4c0e7d0fc1d856d5f8a6184d78c4ae96d4a04c55`. These build-directory artifacts are focused local evidence, not the final canonical qualification record.

The direct installed-route identity mismatch control returned exit 3 before package work when supplied a false expected commit. No user-facing application bundle was built or installed; the local Applications dogfooding rule remains inapplicable to this SDK/test package.

## Deviations and Issues Resolved

- **Source identity race:** Review showed reports could fingerprint a changed checkout after building old binaries. Capture now precedes configure/build, is passed to the installed route, and is rechecked before acceptance.
- **Contradictory package records:** A substring check accepted a correct package record alongside a conflicting duplicate. The parser now requires the exact known row set with unique keys; a control asserts the duplicate is rejected for that reason.
- **Install archive reindex:** The first actual pair check showed CMake’s install-time `ranlib` changes static archive bytes. The pair validator was corrected to verify each route’s retained artifact independently and pair stable source/build identities. The positive reindex control and actual pair both pass.

**Total deviations:** 3 necessary correctness fixes discovered during actual evidence validation and review. No scope expansion.

## Next Phase Readiness

Plan 05 is complete. Plan 06 owns the final documentation pass and the full local canonical check plus the existing Muhtari API 8 NTSC/PAL regressions. The exact-source hosted ref gate remains separate and does not block this local work. No user action is needed.

---
*Phase: 01-dmg-public-consumer-qualification*
*Completed: 2026-11-12*
