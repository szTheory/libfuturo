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
  commits: 3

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
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.Z8m3MK.txt — source/artifact hashes and all three blocked-path stages"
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
    description: Raw INDEX8 snapshots remain intact while independently expected RGB pixels pass actual native layer capture, startup, geometry and negative-control checks.
    requirement: HOST-03
    verification:
      - kind: automated_ui
        ref: "relocated host CTest host_display — layer capture at backing scales 1 and 2; raw and RGB mismatch controls detected"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — macos-host-display-marker in fresh relocated-host evidence"
        status: pass
    human_judgment: false
  - id: D4
    description: All ten native keys map to their selected logical controls, focus loss clears held state, and mapped responder events do not reach AppKit's default beep handling.
    requirement: HOST-04
    verification:
      - kind: unit
        ref: "relocated host CTest host_input — ten mappings, repeats, focus-loss paths and native event handling"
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

**The canonical route now requires fresh, fail-closed evidence that the moved installed native host launches, presents pixels, handles input and shuts down correctly.**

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

## Task Commits

1. **Task 1: require relocated native-host evidence** — `c2dbfb4` (`feat(07-06): require relocated host evidence`).
   **Review fix:** `4ec8055` (`fix(07-06): reject malformed host ctest pid`).
2. **Task 2: publish the local host route and final coverage** — `297f9bb` (`docs(phase-07): publish native host route and coverage`).

## Checks Run

- cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake — production and host evidence controls passed, including the `pid-trailing-garbage` rejection and all isolated failure mutations. The malformed-PID control failed against the original parser and passed after the anchored expression was committed.
- git diff --check, bash -n scripts/check.sh, and sh -n tests/installed-consumer/relocate-consumer.sh — passed.
- `./scripts/check.sh` — passed after the source fix and final product documentation on macOS 26.6.2 arm64: 30/30 CTests and 35/35 required results. The relocated host passed all nine nested tests, with a separate passing identity/isolation result.
- Final root run identity: `libfuturo-relocate.SIbjzw`; current source commit: `4ec8055c4c3d6facd138366b458fb005025ba09d`; source worktree recorded dirty because planning/user-local files were present. Exact dependency pins are Nesturbator `2338608ab184f040620a30d17756f5e06a42d4e3` and Muhtari `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.
- Final host report: `build/check/relocation-reports/relocate-libfuturo-relocate.Z8m3MK.txt`, SHA-256 `70a7e34cd3e83aaf326308a63d110e576572565d6adaa2a7057bd736a6196ab8`. It includes all nine named host CTests, native launch/presentation/retry/lifecycle markers, hashes for the moved artifacts, and fresh CTest process facts.
- Final measured route: configure 1 s, required build 3 s, root CTest 109 s, relocated consumer 29 s. The host-only nested suite also passed in this run.
- GSD code review examined 24 Phase 7 source files and found one warning; the full-decimal PID check and calibrated negative control fixed it. The per-finding disposition is recorded in `07-REVIEW-DISPOSITION.md`.
- GSD security audit closed all 17 unique declared threat rows at tailored ASVS L1 verification depth, including one low-severity accepted in-process trust risk; `threats_open: 0`. This is not an ASVS conformance claim.
- Nyquist classification reports all six requirements automatically covered; `07-VALIDATION.md` maps both Plan 07-06 tasks and remains explicit about unresolved assumptions/prohibitions.
- The screenshot showed a black canvas without visible loaded content. The generated diagnostic passed actual layer-pixel capture; the relocated route passed native launch/presentation, Open-panel retry and CLI retry checks. A user-title run was not performed and is optional.

## Decisions and Scope Limits

- The generated diagnostic remains the automated image oracle. No title compatibility claim is made.
- The host discards bounded PCM scratch and opens no audio device; native audio output remains Phase 8 work.
- The selected evidence is local macOS 26.6.2 arm64. No hosted CI, hardware run, sibling repository operation, publication, product release, or new operational allowance is included.
- The selected cores remain trusted in-process libraries; an unresponsive synchronous core call can delay shutdown. This is not crash isolation or bounded cancellation.
- All ten unresolved spec-less assumptions and all three descriptor-less prohibitions remain flagged; passing tests add finite evidence without inventing missing normative decisions. No ASVS conformance claim is made.

## Issues Encountered

- LaunchServices returned `kLSNoExecutableErr` in the default sandbox despite a valid signed arm64 host bundle. A scoped native GUI run passed the launch check and the complete canonical route.
- Validator calibration exposed two valid producer details: the consumer report contains multiple distinct success markers, and fixture-generation provenance is emitted as a colon-form line. The production validator now recognizes these exact forms and rejects conflicting/missing evidence.
- Code review found that the positive CTest PID expression allowed trailing text. The validator now requires the entire PID field to be a positive decimal integer, and the production-control suite rejects `1234garbage` for the expected reason.

## User Setup Required

None. The documented title launch is optional local dogfooding, not acceptance UAT.

## Next Phase Readiness

Phase 7 is at its verification boundary. Phase 8 remains unplanned and requires separate authorization; no further phase work is included here.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

## Self-Check: PASSED

- The summary and implementation commit are present.
- The final canonical run and fresh relocated-host report are recorded above, and the review finding is marked fixed in the disposition ledger.
- All six deliverables classify as automatically covered by passing checks; unresolved assumptions and prohibitions remain visible above.
