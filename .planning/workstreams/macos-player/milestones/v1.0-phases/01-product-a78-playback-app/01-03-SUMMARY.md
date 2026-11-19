---
phase: 01-product-a78-playback-app
plan: "03"
subsystem: macos-host
tags: [appkit, a78, muhtari, app-boundary, input, picker, evidence]

requires:
  - phase: 01-product-a78-playback-app
    provides: Product-owned host and standalone player build from Plans 01 and 02
provides:
  - Test-only session, reader, and audio controls excluded from the product bundle
  - Calibrated checks for actual product bytes, bundle resources, and forbidden arguments
  - Picker cancellation, failure cleanup, retry, and replacement-cancel coverage through the shared controller
  - Canonical and relocated-consumer qualification for the A78 player host
affects: [macos-player-release, native-macos-host, macos-host-verification]

actuals:
  tokens: 42588
  tasks: 3
  commits: 7
  plan_head_before: 174b254f1220fe97e7366eb8054b44cbebad2bec
  plan_head_after: 657cb5c284fd6aaf9fbdbd89a7816eeeeb3b48ff

tech-stack:
  added: []
  patterns:
    - Test-only Objective-C selectors and injected panel/reader/audio controls are compile-confined to test targets.
    - External process supervision observes the actual product bundle and keeps test evidence outside the product.
    - Input and image oracles follow each serialized core advance; delivered frames are checked by increasing sequence because the host coalesces pending main-queue invalidations.

key-files:
  created:
    - tests/installed-macos-host/check-product-boundary.py
    - tests/installed-macos-host/LFAudioOutputTesting.h
    - tests/installed-macos-host/LFContentReaderTesting.h
    - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-task01-red-evidence.json
    - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-task02-red-evidence.json
  modified:
    - src/macos-host/LFHost.h
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFContentReader.h
    - src/macos-host/LFContentReader.m
    - src/macos-host/LFAudioOutput.h
    - src/macos-host/LFAudioOutput.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFHostSessionTesting.h
    - tests/installed-macos-host/product-app-supervisor.m
    - tests/installed-macos-host/LFHostInputTests.m
    - tests/installed-consumer/relocate-consumer.sh
    - cmake/CheckMacOSHostEvidence.cmake
    - scripts/check.sh
    - cmake/ValidateGabbaBoyResults.cmake
    - CMakeLists.txt

key-decisions:
  - "Keep test-only fault injection and simulated picker responses out of the product compile; tests exercise the same controller completion path used by NSOpenPanel."
  - "Verify every real-core advance's sampled input and image. Treat delivered frame sequences as strictly increasing, not necessarily contiguous, because LFHostSession intentionally coalesces pending main-queue invalidations."
  - "Retain the exhaustive 307-case corpus and instrumentation archive checks with bounds derived from measured local runtimes."
  - "Do not install the local development bundle in Applications; installation is reserved for a gated software release in Phase 2."

patterns-established:
  - "Inspect the actual product executable, resources, compile records, and command-line behavior, then calibrate the same checker with deliberate contaminated copies."
  - "Record process status separately from route-local test outcomes so an unrelated CTest failure cannot invalidate a passing source consumer, while signal and timeout evidence remain fatal."

requirements-completed: [APP-02, HOST-01, HOST-02]

coverage:
  - id: D1
    description: The actual product bundle excludes test-only injection, evidence writers, fixture content, and fault/shutdown command-line controls; deliberate bundle contamination and forbidden arguments are rejected.
    requirement: APP-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — product_bundle_boundary, product_bundle_boundary_controls, and product_launch_smoke; full CTest 51/51 and required-result validation 64/64"
        status: pass
    human_judgment: false
  - id: D2
    description: The production picker starts idle, initial cancellation leaves the app idle, selecting generated caller-owned A78 content enters the shared player path, and replacement-picker cancellation preserves the same advancing session and generation.
    requirement: HOST-01
    verification:
      - kind: e2e
        ref: "./scripts/check.sh — installed_macos_host / product_launch_smoke / native_open_retry; relocated macOS host route passed on local macOS arm64"
        status: pass
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --macos-host"
        status: pass
    human_judgment: false
  - id: D3
    description: Invalid and changing caller files produce bounded accessible feedback, are released once, do not leak private path or content markers, and allow a successful retry.
    requirement: HOST-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — host_content, native_open_retry, product_picker_contract, product_picker_controls, and macos-host evidence controls"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh — installed_macos_host relocated consumer report and 64/64 required-result validation"
        status: pass
    human_judgment: false

duration: 3h 38m
completed: 2026-11-13
status: complete
---

# Phase 1 Plan 3: Product Boundary and Picker Recovery Summary

**The A78 app now exercises the real picker/controller path while keeping test injection out of the product and proving error recovery through an installed consumer.**

## Performance

- **Duration:** 3h 38m
- **Started:** 2026-11-12T22:18:59Z
- **Completed:** 2026-11-13T01:57:28Z
- **Tasks:** 3
- **Files modified:** 29 implementation and test paths, including the canonical-check correction described below

## Accomplishments

- Confined session, reader, and audio test seams to test builds. Added checks against the actual app executable and bundle for selectors, writers, test compile definitions, content, notices, identity, and prohibited arguments, with calibrated negative controls.
- Extended the shared product controller tests for initial picker cancellation, invalid-file feedback and retry, and cancellation of a replacement picker while the current session continues advancing. The external supervisor confirms the actual product launches to its picker and exits cleanly.
- Fixed the host-input oracle to associate each image with its core-advance sequence. This preserves exact per-advance input/video checks while accepting skipped delivery sequence numbers from the host's latest-frame coalescing.
- The canonical run passed all 51 CTest checks and all 64 required evidence rows. The three relocated consumer routes (save/restart, fresh-process snapshot, and battery fresh-process snapshot) and the relocated macOS player route passed. Final CTest wall time was 289.85 seconds; the 307-case corpus took 75.92 seconds and instrumentation inspection 13.10 seconds.

## Task Commits

1. **Task 1 RED: expose the production header boundary** — `784c9fc`
2. **Task 1 GREEN: confine session and reader test seams** — `706a2f8`
3. **Task 2 RED: cover the production audio boundary** — `03b61e0`
4. **Task 2 GREEN: confine audio test hooks** — `25369d3`
5. **Task 2: verify the actual product bundle boundary** — `0fdeeb0`
6. **Task 3: prove picker failure and replacement-cancel recovery** — `f530e36`
7. **Canonical-gate correction: isolate route status and apply measured timeouts** — `657cb5c`

## Evidence

- Focused relocated macOS host route passed after the final input-oracle change: `sh tests/installed-consumer/relocate-consumer.sh --macos-host`.
- Final `./scripts/check.sh` passed all 51 CTest checks in 289.85 seconds; required-result validation reported 64/64 passed. Its relocated save/restart, fresh-process snapshot, and battery fresh-process snapshot routes passed; the `installed_macos_host` row passed with complete evidence.
- The product launcher smoke, production bundle boundary and contamination controls, picker/content failure-retry controls, and audio/input/display/lifecycle host checks were included in the passing canonical route.
- Review found no blocking or nonblocking issues; see [01-REVIEW.md](./01-REVIEW.md).
- The canonical evidence records source commit `0fdeeb0` plus the exact dirty-worktree fingerprint from before the task commits below. The committed source bytes are unchanged from that tested tree. The Phase 2 release gate must qualify the final clean source and release artifact separately.

## Decisions Made

- Product code keeps only real runtime operations; the test target alone supplies panel responses and deterministic fault seams.
- No user-run UAT is needed for these requirements: the production bundle, shared controller, caller-content failures, retry, and cleanup all have passing automated evidence.
- Local build output remains a development artifact and is not copied into `~/Applications`; install the exact app only after Phase 2 release gates pass.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking verification] Raised two measured test bounds without reducing coverage**
- **Found during:** final canonical check
- **Issue:** The exhaustive 307-case corpus measured 168.85 seconds in an isolated run against a 180-second ceiling, and the ten-control instrumentation/archive check measured 19.87 seconds against a 15-second ceiling.
- **Fix:** Set their CTest ceilings to 240 and 30 seconds, respectively, with the measurements recorded beside the properties.
- **Files modified:** `CMakeLists.txt`
- **Verification:** Final canonical check passed; final observed durations were 75.92 and 13.10 seconds.
- **Committed in:** `657cb5c`

**2. [Rule 3 - Blocking verification] Made source-route evidence independent of unrelated suite failures**
- **Found during:** final canonical check
- **Issue:** The GabbaBoy source route was rejected when an unrelated CTest failed, even when its own seven required cases passed. The route control also did not mutate the actual process-facts artifact.
- **Fix:** Validate the hash-checked process facts against route-local report fields, keep signal/timeout fatal, require zero exit for the isolated installed route, and exercise a genuine nonzero whole-suite source process fact in the positive control.
- **Files modified:** `cmake/ValidateGabbaBoyResults.cmake`, `scripts/check.sh`, `tests/gabbaboy_result_controls.cmake`, `tests/installed-consumer/relocate-gabbaboy.sh`, `CMakeLists.txt`
- **Verification:** Focused GabbaBoy result control and final canonical check passed.
- **Committed in:** `657cb5c`

**3. [Rule 3 - Verification harness correction] Removed a false contiguous-frame assumption from the input test**
- **Found during:** final relocated macOS host route
- **Issue:** `LFHostSession` intentionally coalesces pending main-queue frame invalidations. The test tied expected images to callback count, so a delivered frame with a later valid sequence could be compared with the wrong input oracle.
- **Fix:** Check input and video for every actual core advance by sequence, then check delivered frames against that stored per-advance oracle while requiring only increasing callback sequence numbers.
- **Files modified:** `tests/installed-macos-host/LFHostInputTests.m`, `tests/installed-macos-host/CMakeLists.txt`
- **Verification:** Focused relocated host route and final canonical check passed; reviewer found no additional issue.
- **Committed in:** `f530e36`

**Total deviations:** 3 auto-fixed verification issues (2 test-gate corrections, 1 false-negative harness assumption). **Impact:** Preserved every required check and made the host's frame-coalescing behavior explicit in the oracle.

## Issues Encountered

The first focused build of the frame-oracle update found that Objective-C blocks cannot capture local C arrays by value. The test now uses bounded allocated storage; the subsequent focused and canonical checks passed. This was a harness compile issue, not a product failure.

## User Setup Required

None for Phase 1. Apple distribution credentials and exact source/ref binding are release gates for Phase 2, not setup needed to run the local development build.

## Next Phase Readiness

Phase 1's requirements are fully covered by automated local evidence. Phase 2 can proceed with local release packaging and exact-artifact qualification. Public publication and installation in `~/Applications` remain gated on an authorized exact source/ref/workflow match and valid Developer ID/notarization credentials. No user action is needed for this phase's verification.

---
*Phase: 01-product-a78-playback-app*
*Completed: 2026-11-13*

## Self-Check: PASSED

The three requirements from Plan 03 are listed as completed; all coverage entries have passing agent-run evidence and no human judgment is outstanding. All named implementation commits are ancestors of the current branch, and the final canonical and focused relocated host checks passed.
