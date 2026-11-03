---
phase: 07-silent-interactive-host
plan: "06"
subsystem: native-host
tags: [appkit, relocation, ctest, evidence, documentation]

requires:
  - phase: 07-silent-interactive-host
    provides: Relocated native host and nine registered checks from plans 07-01 through 07-05
provides:
  - Fail-closed source/artifact-bound relocated native-host acceptance evidence
  - Calibrated host evidence rejection controls wired through the production validator
  - Reproducible moved-package host instructions and final Phase 7 coverage map
affects: [phase-8-audio, native-host]

actuals:
  tokens: 25326
  tasks: 2
  commits: 4

tech-stack:
  added: []
  patterns: [source/artifact-bound evidence, exact test inventory validation, negative-control calibration]

key-files:
  created:
    - cmake/CheckMacOSHostEvidence.cmake
    - docs/native-macos-host.md
  modified:
    - CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh
    - tests/installed-macos-host/CMakeLists.txt
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - docs/development.md
    - .planning/phases/07-silent-interactive-host/07-VALIDATION.md
    - .planning/PRODUCT-ROADMAP.md
    - tests/installed-macos-host/LFInputState.h
    - tests/installed-macos-host/LFInputState.m
    - tests/installed-macos-host/LFInputTests.m
    - tests/installed-macos-host/main.m

key-decisions:
  - "Keep the root CTest execution result separate from the required identity/isolation proof for the relocated host."
  - "Bind every required host test, native launch marker and installed artifact to the fresh relocated report with sanitized relative paths and hashes."
  - "Keep the generated diagnostic as the automated pixel oracle; a separate user-title try is optional and makes no compatibility claim."

patterns-established:
  - "A shared production validator accepts only fresh, complete host evidence and runs the same validator against deliberately damaged fixtures."
  - "The canonical route records CTest registration, execution, status, process facts and artifact identity as separate evidence."

requirements-completed: [HOST-01, HOST-02, HOST-03, HOST-04, HOST-06, HOST-07]

coverage:
  - id: D1
    description: The moved installed package configures and links the native host only from relocated libfuturo, Nesturbator and Muhtari artifacts; source, build and staging paths remain unavailable during required stages.
    requirement: HOST-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — required installed_macos_host identity/isolation row; macos-host-package-resolution=libfuturo,nesturbator,muhtari:relocated"
        status: pass
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.OipK4p.txt — source/artifact hashes and all three blocked-path stages"
        status: pass
    human_judgment: false
  - id: D2
    description: The Open panel and --content route use the same bounded content path, return to idle after errors, and can retry the generated diagnostic without adding a title-specific profile.
    requirement: HOST-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — macos-host-open-retry-marker and macos-host-cli-retry-marker"
        status: pass
      - kind: integration
        ref: "relocated host CTest host_content — empty, size, nonregular, read, growth, allocation, EINTR and cleanup cases"
        status: pass
    human_judgment: false
  - id: D3
    description: Raw INDEX8 snapshots remain intact and independent literal RGB and geometry checks pass on the separately constructed test layer; this plan's relocated native smoke confirms presentation callbacks and exit but does not inspect production LFHostView pixels. See the dated correction below and Plan 07-07 for production-view evidence.
    requirement: HOST-03
    verification:
      - kind: automated_ui
        ref: "relocated host CTest host_display — capture of the test-created layer at backing scales 1 and 2; raw and RGB mismatch controls detected"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — host_display and native-window callback/exit markers in fresh relocated-host evidence; neither captured production LFHostView pixels"
        status: pass
    human_judgment: false
  - id: D4
    description: W/A/S/D/F map by typed letter or US physical position, aliases hold independently, unmapped keys are consumed without entering AppKit text handling, and focus loss clears held state.
    requirement: HOST-04
    verification:
      - kind: unit
        ref: "relocated host CTest host_input — ten logical controls, typed-letter/US-position aliases, independent alias holds, unmapped-key consumption, repeats and focus-loss paths"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — macos-host-input-marker and native window smoke"
        status: pass
    human_judgment: false
  - id: D5
    description: The native host starts immediately, follows the exact rational cadence with one in-flight advance, skips expired work, and drains asynchronous close without claiming real-time timing.
    requirement: HOST-06
    verification:
      - kind: unit
        ref: "relocated host CTests host_timing, host_input_session and host_tracer — cadence, sampling, buffer ownership and cleanup markers"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — macos-host-timing-marker and lifecycle markers in the fresh host report"
        status: pass
    human_judgment: false
  - id: D6
    description: Close, quit and load-error shutdown prevent new reservations, drain already reserved work, keep AppKit responsive and destroy the session exactly once.
    requirement: HOST-07
    verification:
      - kind: automated_ui
        ref: "relocated host CTest native_lifecycle — advance-close, advance-quit and load-error-close"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — macos-host-lifecycle-marker in the identity-bound host report"
        status: pass
    human_judgment: false

assumptions:
  - requirement_id: HOST-01
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-01 spec-less moved-prefix/native-launch probe remains flagged; evidence covers the selected local launch boundary, not a wider contract."
  - requirement_id: HOST-02
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-01 spec-less default-profile/content probe remains flagged; the finite reader matrix does not establish arbitrary parser safety."
  - requirement_id: HOST-03
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-05 spec-less presentation probe remains flagged; local layer capture does not establish calibrated hardware colors."
  - requirement_id: HOST-04
    category: adjacency
    status: unresolved
    flagged: true
    statement: "07-03 spec-less adjacent/repeated key-transition probe remains flagged; finite native sequences do not establish a broader event-order contract."
  - requirement_id: HOST-04
    category: empty
    status: unresolved
    flagged: true
    statement: "07-03 spec-less empty/single/null input probe remains flagged; observed released, supported-key and no-mutation cases are finite evidence only."
  - requirement_id: HOST-04
    category: ordering
    status: unresolved
    flagged: true
    statement: "07-03 spec-less equal-time ordering probe remains flagged; the tested main-thread and advance-start sequence does not establish a general ordering guarantee."
  - requirement_id: HOST-06
    category: adjacency
    status: unresolved
    flagged: true
    statement: "07-04 spec-less deadline/stop adjacency probe remains flagged; tested equality and reservation order do not resolve an absent specification."
  - requirement_id: HOST-06
    category: empty
    status: unresolved
    flagged: true
    statement: "07-04 spec-less idle/initial/stopped probe remains flagged; finite zero-idle and immediate-start cases do not resolve an absent specification."
  - requirement_id: HOST-06
    category: ordering
    status: unresolved
    flagged: true
    statement: "07-04 spec-less duplicate/stale ordering probe remains flagged; scheduler and generation tests do not establish a broader ordering contract."
  - requirement_id: HOST-07
    category: unclassified
    status: unresolved
    flagged: true
    statement: "07-02 spec-less cleanup probe remains flagged; core crash containment and cancellation of a hung synchronous core call remain outside the demonstrated boundary."

prohibitions:
  - statement: "MUST NOT persist caller-supplied title paths or bytes in logs, fixtures, reports, or tracked artifacts."
    status: unresolved
  - statement: "MUST NOT represent the exact cadence target or ordered close as a real-time delivery or bounded core-call cancellation guarantee."
    status: unresolved
  - statement: "MUST NOT present the emulator palette approximation or exposed 320:242 raster as calibrated Atari hardware or CRT output."
    status: unresolved

duration: 48 min
completed: 2026-11-03
status: complete
---

# Phase 7 Plan 06: Relocated Host Evidence and User Guide

**The canonical route requires fresh, fail-closed evidence that the moved host launches, handles input and shuts down; this run did not capture production-view pixels.**

## Performance

- **Duration:** about 48 minutes
- **Started:** 2026-11-03T07:21:40Z
- **Completed:** 2026-11-03T08:09:17Z
- **Tasks:** 2
- **Files modified:** 10 implementation/documentation files plus this phase record

## Accomplishments

- Added a shared host-report validator that binds the exact source and dependency pins, generated fixture, relocated package/archive/executable hashes, nine-test CTest inventory, JUnit, logs, child process facts, native launch/presentation/close markers and source/build/staging isolation stages.
- Registered a distinct required `installed_macos_host` consumer result. It cannot be satisfied by the existing headless save report or by a hosted row marked unsupported.
- Calibrated the production validator with a valid report and negative controls for missing registration/report/markers, failed or timed-out children, skipped/cancelled/disabled/evidence-free tests, incorrect pins and artifact identity, missing isolation, headless-only and unexpected unsupported evidence.
- Documented the actual moved-package local launch route, controls, content limits, cadence, shutdown behavior, silent PCM scratch, palette provenance and approximation, display geometry, and trust/scope limits.
- Reconciled the Phase 7 validation map and rolling roadmap. Ten spec-less assumptions and three descriptor-less prohibitions remain explicitly unresolved for the phase verifier.
- Addressed the maintainer's report that W/A/S/D/F produced system beeps: the native view now recognizes typed letters as well as the existing US physical positions, tracks aliases independently while held, and consumes unmapped game-view keys.

## Task Commits

1. **Task 1: require relocated native-host evidence** — `c2dbfb4` (`feat(07-06): require relocated host evidence`).
   **Review fix:** `4ec8055` (`fix(07-06): reject malformed host ctest pid`).
2. **Task 2: publish the local host route and final coverage** — `297f9bb` (`docs(phase-07): publish native host route and coverage`).
3. **Maintainer-reported input follow-up:** accept typed W/A/S/D/F letters, preserve US-position controls, and consume unmapped game-view keys — `9cce985` (`fix(07-03): accept typed keys without system beeps`).

## Checks Run

- cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake — production and host evidence controls passed, including the `pid-trailing-garbage` rejection and all isolated failure mutations. The malformed-PID control failed against the original parser and passed after the anchored expression was committed.
- git diff --check, bash -n scripts/check.sh, and sh -n tests/installed-consumer/relocate-consumer.sh — passed.
- `./scripts/check.sh` — passed after the committed input fix on macOS 26.6.2 arm64: 30/30 CTests and 35/35 required results. The relocated host passed all nine nested tests, including the expanded input marker, with a separate passing identity/isolation result. The focused `host_input` target also passed.
- Final root run identity: `libfuturo-relocate.JKP6qK`; source commit: `9cce985dd358eac6a0b0580a53e27634adba9d90`; source worktree recorded dirty because planning/user-local files were present. Exact dependency pins are Nesturbator `2338608ab184f040620a30d17756f5e06a42d4e3` and Muhtari `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.
- Final relocated host report: `build/check/relocation-reports/relocate-libfuturo-relocate.OipK4p.txt`, SHA-256 `86fecb19df246b4ceba442eded140519481659df1bef1fb86063e4cabdb015f1`. It includes all nine named host CTests, the typed-letter/US-position/alias input marker, native launch/presentation/retry/lifecycle markers, moved-artifact hashes, and fresh CTest process facts.
- Final measured route: configure 1 s, required build 3 s, root CTest 109 s, relocated consumer 30 s. The host-only nested suite also passed in this run.
- GSD code review examined 25 Phase 7 files and found one warning; the full-decimal PID check and calibrated negative control fixed it. Follow-up reviews found no additional input-fix findings. The per-finding disposition is recorded in `07-REVIEW-DISPOSITION.md`.
- GSD security audit closed all 17 unique declared threat rows at tailored ASVS L1 verification depth, including one low-severity accepted in-process trust risk; a focused re-audit confirmed the input alias change did not reopen T-07-07/T-07-08. `threats_open: 0`. This is not an ASVS conformance claim.
- Nyquist classification reports all six requirements automatically covered; `07-VALIDATION.md` maps both Plan 07-06 tasks and remains explicit about unresolved assumptions/prohibitions.
- The screenshot showed a black canvas without visible loaded content. The generated diagnostic passed pixel capture from a separately constructed test layer; the relocated route passed native launch/presentation callbacks, Open-panel retry, CLI retry, and process-exit checks. This run did not inspect pixels or geometry from production `LFHostView`. The reported key beeps led to typed-letter aliases and unmapped-key consumption; a separate title run was not performed and remains optional.

## Dated evidence correction — 2026-11-03

This later correction preserves the 07-06 commands, results, dates, and artifact identities above. Plan 07-05's `host_display` used deterministic port-0 fire and verified literal pixels and geometry on a separately constructed test `CALayer` tree; it did not establish pixels or geometry from production `LFHostView`. Plan 07-06's relocated smoke supplied released input and proved native-window presentation callbacks, close, retry behavior, and owned-process exit; it did not capture production pixels.

The verifier diagnosed this gap as G-07-1 / UAT test 25. Plan 07-07 subsequently added a private relocated-smoke mode that seeds port-0 fire before the first advance, captures the attached production view after its first completed presentation, checks literal RGBA and independently computed 320:242 fit/letterboxing, and requires calibrated RGB/geometry and report/log marker rejection controls. Its actual execution record is [07-07-SUMMARY.md](07-07-SUMMARY.md). On the passing post-commit run, source commit `1132a46f7e6c174f4863b3c4c0749f775560a43b` and relocated host report `build/check/relocation-reports/relocate-libfuturo-relocate.yb07hC.txt` bind the installed artifacts and process facts. The production-view observation is in `build/check/relocation-reports/host-artifacts/libfuturo-relocate.yb07hC/ctest-junit.xml` and its digest-bound log; it recorded backing scale 2, view bounds 656×480 points / 1312×960 pixels, and a centered 960×726 backing-pixel video frame at (176,117). The dedicated `macos-host-production-view-marker` is present once in the report/log. This local software raster check does not establish hardware color calibration, multiple-display behavior, or a separate title run.

## Decisions and Scope Limits

- The generated diagnostic remains the automated image oracle. No title compatibility claim is made.
- The host discards bounded PCM scratch and opens no audio device; native audio output remains Phase 8 work.
- The selected evidence is local macOS 26.6.2 arm64. No hosted CI, hardware run, sibling repository operation, publication, product release, or new operational allowance is included.
- The selected cores remain trusted in-process libraries; an unresponsive synchronous core call can delay shutdown. This is not crash isolation or bounded cancellation.
- All ten unresolved spec-less assumptions and all three descriptor-less prohibitions remain flagged; passing tests add finite evidence without inventing missing normative decisions. No ASVS conformance claim is made.

## Issues Encountered

- LaunchServices returned `kLSNoExecutableErr` when the canonical check ran inside the default sandbox. The required escalated native GUI run launched the relocated app and passed the complete canonical route.
- Validator calibration exposed two valid producer details: the consumer report contains multiple distinct success markers, and fixture-generation provenance is emitted as a colon-form line. The production validator now recognizes these exact forms and rejects conflicting/missing evidence.
- Code review found that the positive CTest PID expression allowed trailing text. The validator now requires the entire PID field to be a positive decimal integer, and the production-control suite rejects `1234garbage` for the expected reason.

## User Setup Required

No user-run title test is required. The verifier's four decision items are saved in `07-UAT.md`; the separate-title run remains optional.

## Next Phase Readiness

Phase 7 is at its verification boundary. Phase 8 remains unplanned and requires separate authorization; no further phase work is included here.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

## Self-Check: PASSED

- The summary and implementation commit are present.
- The original canonical run and fresh relocated-host report are recorded above as Plan 07-06 history; its checks did not include production-view capture. The later G-07-1 result is linked separately in the dated correction.
- All six Plan 07-06 deliverables classify as automatically covered by their original checks; unresolved assumptions and prohibitions remain visible above, and the new production-view claim is assigned to Plan 07-07.
