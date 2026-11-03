---
phase: 07-silent-interactive-host
plan: "07-07"
subsystem: testing
tags: [AppKit, LFHostView, Quartz, CTest, native-host, pixel-oracle]

requires:
  - phase: 07-silent-interactive-host
    provides: Relocated installed-host session, production LFHostView and canonical evidence-validator route from Plans 07-01 through 07-06
provides:
  - Deterministic first-advance input and literal RGBA capture from the relocated host's actual production LFHostView
  - Independent actual-frame fit, letterbox and nearest-replication checks at the observed backing scale
  - Required production-view report/log marker and calibrated RGB, geometry and missing-marker controls
affects: [phase-07-verification, HOST-03]

actuals:
  tokens: 24093 # Measured as chars/4 over the declared-path diff and this summary.
  tasks: 2
  commits: 3
plan_head_before: d3b1503de63e9b11f0a15e86828c7a33fe59ffeb
plan_head_after: 963f22bac7f01f7f9092242ee67a4a64bae65b10

tech-stack:
  added: []
  patterns:
    - Private smoke mode gates deterministic input and capture without changing normal runs or public API.
    - Production presentation evidence is checked at the attached view-owned layer tree after matching transaction completion.
key-files:
  created:
    - .planning/phases/07-silent-interactive-host/07-07-SUMMARY.md
    - tests/installed-macos-host/native-smoke-cleanup.sh
    - tests/installed-macos-host/test-native-smoke-cleanup.sh
  modified:
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/run-native-smoke.sh
    - tests/installed-consumer/relocate-consumer.sh
    - cmake/CheckMacOSHostEvidence.cmake
    - .planning/phases/07-silent-interactive-host/07-06-SUMMARY.md
    - .planning/phases/07-silent-interactive-host/07-VALIDATION.md
    - .planning/phases/07-silent-interactive-host/07-UAT.md
    - .planning/ROADMAP.md
    - .planning/PRODUCT-ROADMAP.md
key-decisions:
  - "Keep the fixed port-0 fire input and capture behind the existing private bounded smoke mode."
  - "Use literal generated diagnostic RGBA and the actual attached LFHostView/layer geometry as the production oracle."
  - "Keep Phase 7 verifier review open and Phase 8 unplanned after closing this gap plan."
patterns-established:
  - "A relocated native-window result is accepted only when its dedicated production-view marker is present in both the identity-bound report and CTest log."
  - "Corrupt the captured RGB and observed geometry independently to prove the same comparators reject bad production evidence."
requirements-completed: [HOST-01, HOST-03, HOST-06, HOST-07]

coverage:
  - id: D1
    description: The private relocated smoke seeds port-0 fire before first advance while normal caller input and content behavior stay unchanged.
    requirement: HOST-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh; relocated native_window_smoke; report run libfuturo-relocate.ATVN50"
        status: pass
    human_judgment: false
  - id: D2
    description: The first completed presentation from the attached production LFHostView matches the independent full startup RGBA oracle.
    requirement: HOST-03
    verification:
      - kind: automated_ui
        ref: "relocated native_window_smoke; production-view-observation in host-artifacts/libfuturo-relocate.GmBemJ/ctest-junit.xml"
        status: pass
    human_judgment: false
  - id: D3
    description: Actual production view bounds, backing scale, video-layer frame, letterbox bars and nearest-pixel transition match independently calculated 320:242 geometry.
    requirement: HOST-03
    verification:
      - kind: automated_ui
        ref: "relocated native_window_smoke; observed 2x backing scale and 3x source-pixel replication"
        status: pass
    human_judgment: false
  - id: D4
    description: Corrupted RGB and geometry observations fail their comparators, and omitted or changed production markers fail canonical evidence validation.
    requirement: HOST-03
    verification:
      - kind: integration
        ref: "required_result_controls CTest; macos_host_evidence_controls and production marker report/log controls"
        status: pass
    human_judgment: false
  - id: D5
    description: The canonical relocated consumer requires the production-view marker alongside existing child-exit and artifact-identity evidence.
    requirement: HOST-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh; required-results.tsv; relocated report and digest-bound CTest log"
        status: pass
    human_judgment: false

metrics:
  duration: 48min
  completed: 2026-11-03
  status: complete
---

# Phase 7 Plan 07: Production LFHostView Pixel Evidence Summary

**The relocated native smoke now proves generated startup pixels and 320:242 raster geometry at the actual production LFHostView boundary.**

## Performance

- **Duration:** 48 minutes of plan execution through task and evidence reconciliation; the final post-bookkeeping canonical recheck is recorded below.
- **Started:** 2026-11-03T10:36:49Z (execution-state initialization; RED run began at 10:42:49Z).
- **Completed:** 2026-11-03T11:29:57Z (final canonical recheck).
- **Tasks:** 2 of 2.
- **Plan files:** 9 declared paths modified; this summary is normal execution bookkeeping.

## Accomplishments

- The private `--test-production-view` route supplies port-0 fire (`0x0001`) through the existing serialized session input route before the first advance. Normal interactive runs retain released initial input and arbitrary caller content.
- The relocated host captures the attached, production `LFHostView` layer tree after its matching generation and sequence completes, before steady updates. Its bounded opaque sRGB RGBA8 capture matches the independent literal diagnostic raster, including black rows 0–223, the transition at `(64,224)` to `(58,43,0,255)`, neighboring samples, orientation, alpha and lower-right pixels.
- The actual video-layer frame matches centered 320:242 fit with letterboxing and nearest filters. The observed view bounds are 656×480 points / 1312×960 backing pixels at scale 2; the video frame is 960×726 backing pixels at offset `(176,117)`. The transition occupies 3×3 backing samples per source pixel in this run.
- RGB and geometry mutations are rejected by their production comparators. The canonical evidence validator rejects an omitted report marker, a changed report marker, and an omitted marker from a digest-updated CTest log.
- Historical 07-05/07-06 claims are corrected to distinguish the earlier test-created layer from this actual production-view capture. UAT test 25 closes G-07-1 from the automated evidence; both roadmaps keep Phase 7 verification open and Phase 8 unplanned.

## Canonical Evidence

The final post-bookkeeping `./scripts/check.sh` run exited 0 on macOS 26.6.2 arm64. Root CTest completed 30/30 tests in 123 seconds; process facts report PID 68076, exit 0, no signal, no timeout and no sanitizer diagnostics. All 35 required result rows passed. The relocated macOS host CTest completed 9/9 tests in 19 seconds; its process facts report PID 69500, exit 0, no signal and no timeout. Its `native_window_smoke` case took 1.012 seconds. The smoke wrapper waited for its owned app child to complete before passing. `git diff --check` and both shell syntax checks exited 0.

The final verification identity records overall consumer run `libfuturo-relocate.Oz9aFu` and nested host report run `libfuturo-relocate.WVbSpj`. The run used source commit `963f22bac7f01f7f9092242ee67a4a64bae65b10` (worktree recorded dirty from plan/state metadata), Nesturbator `2338608ab184f040620a30d17756f5e06a42d4e3`, and Muhtari `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`. The relocated production-view report is `build/check/relocation-reports/relocate-libfuturo-relocate.WVbSpj.txt`, SHA-256 `7794ea32ba2c71f03d2222632759bfc43a56d6f82349927ffdf1f87d3f887f94`; it binds the installed libfuturo archive SHA-256 `2a34be59bdba89cacc17e19557017fca9b2e94c036ade85b57d328a7ad46ee8f`. Its host CTest log and JUnit SHA-256 values are `0d7c4fbf10d38d7353d6d280a51692fa23746ef316216ac95c4bc857c2470e61` and `ec6a695559d1d73ee30217b44dab285ca082b3252a80510081bd613fd799d706`; the root CTest log and JUnit SHA-256 values are `749ca84a400b009837d2946142582e0ad2d52b5ac722b957a6e86c485aa16b2a` and `103eb69d739c7f4a7d960b6a9cc4ef18fea06794f13adcea85c835a3b6181704`. The dedicated marker appears once in the report and once in its digest-bound CTest log. The smoke wrapper waits for its owned app child to complete before passing.

The `required_result_controls` CTest passed, including the production-marker controls: omitted report field → `host-required-field-missing-or-duplicate`; changed report marker → `host-required-marker-missing`; omitted marker from a digest-updated CTest log → `host-ctest-log-marker-missing`. The RGB and geometry corruption controls were also required to fail their matching comparators before the untouched observations passed.

No hosted CI dispatch, hardware run, audio output, sibling repository operation, user title, whole-desktop capture or visual maintainer review occurred. The evidence is for the generated project-owned diagnostic, one observed macOS arm64 backing scale and the relocated installed consumer only.

## Code Review Follow-up

The Phase 07 source review found that failure cleanup signaled the owned AppKit process but did not confirm its exit before deleting scratch. Commit `80e4371` added bounded TERM polling, SIGKILL escalation for only the process carrying this smoke's unique result path, and scratch preservation if that process still survives. A shell control inside the existing native-smoke CTest covers graceful exit, escalation and stuck-process preservation before its single AppKit launch.

After that fix, `./scripts/check.sh` exited 0 on macOS 26.6.2 arm64: root CTest passed 30/30 in 121.47 seconds, relocated host CTest passed 9/9 in 21.56 seconds, and all 35 required result rows passed. The cleanup marker `native_smoke_cleanup: term=waited escalation=kill-confirmed stuck=preserved result=pass` and the production-view marker appear in the fresh host log. The smoke reports CTest exit 0; a post-run process query found no matching `installed_macos_host` or `libfuturo-host-smoke` process.

The overall run is `libfuturo-relocate.OEnzZK`, with source commit `80e4371943ba187991c2752c8838ab1bc052457f` and the worktree recorded dirty due to unrelated local paths and planning artifacts. The nested host report is `build/check/relocation-reports/relocate-libfuturo-relocate.fPVn1f.txt` (SHA-256 `73594ef7d2bea84ff818493d04499e2701d64b0d2272dee9a35ee4546aa11e80`); its CTest log and JUnit SHA-256 values are `c176408baf33900eb5e9ea305d7b5ff152d8c6f9b24cc056ae3467c42ab4e277` and `4bf5f4a41dd85263a15309af3c36a4d80e8266bc60a56100dfdb797622f8cd0d`. The overall consumer report SHA-256 is `e6b23af6d02fe5f42df9a3f1138c6d603e967154b23454866a22770253aa100b`. Dependency pins remain Nesturbator `2338608ab184f040620a30d17756f5e06a42d4e3` and Muhtari `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.

## TDD Gate Compliance

- **RED:** `./scripts/check.sh` exited 1 because the registered `native_window_smoke` target ran and failed the planned missing-production-view-marker assertion; its nested JUnit report showed 8 passing tests and exactly that one failing test. `gsd_run check tdd-red-evidence build/check/07-07-red-evidence.json --raw` returned `RED_EVIDENCE_OK`. The recorded semantic assessment confirms this was an assertion on missing evidence, not a build, fixture or discovery failure.
- **GREEN:** Commit `1132a46` added the private deterministic input, actual-view capture, independent pixel/geometry comparators and fail-closed marker route. The final canonical run above passed the full root and relocated-host suites and required controls.
- **REFACTOR:** No separate refactor-only change was needed after GREEN; correctness fixes discovered while building the slice were included in the implementation commit and covered by the final canonical run.
- **Commits:** RED `f2ed619`; GREEN `1132a46`; evidence reconciliation `963f22b`.

## Task Commits

1. **Task 1: Require literal production-view pixels through the relocated native smoke** — `f2ed619` (RED), `1132a46` (implementation).
2. **Task 2: Reconcile historical display claims and current gap evidence** — `963f22b` (docs).

## Files Created/Modified

- `tests/installed-macos-host/main.m` — private port-0 seed, first completed production-view capture, independent RGB/geometry oracle and corruption controls.
- `tests/installed-macos-host/run-native-smoke.sh` — require the dedicated marker and owned-process completion; preserve failure without a false legacy success marker and wait for owned-app exit on failure.
- `tests/installed-macos-host/native-smoke-cleanup.sh` and `test-native-smoke-cleanup.sh` — bounded process cleanup and TERM/KILL/preservation regression control.
- `tests/installed-consumer/relocate-consumer.sh` — carry the production marker into the relocated identity-bound report.
- `cmake/CheckMacOSHostEvidence.cmake` — fail-closed report/log marker validation and omission/change controls.
- `.planning/phases/07-silent-interactive-host/07-06-SUMMARY.md`, `07-VALIDATION.md`, `07-UAT.md`, `ROADMAP.md`, and `PRODUCT-ROADMAP.md` — correct historical evidence, close the UAT gap, and reconcile current plan/evidence state.

## Decisions Made

- The deterministic input and pixel capture remain private to the bounded smoke mode; the public host API and ordinary input/content path do not change.
- Production acceptance uses the actual attached `LFHostView` tree and observed geometry, not a separately constructed layer or palette-derived expected values.
- Automated UAT closes only G-07-1. Phase 7 remains for verifier review; Phase 8 remains unplanned.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected Quartz bitmap row mapping after the first RGB mismatch.**
- **Found during:** Task 1.
- **Issue:** The backing bitmap's row 0 is bottom-origin, while the source oracle was indexed top-down, so the first comparison read another pattern row.
- **Fix:** Map backing capture rows through the observed bottom-origin bitmap convention before comparing to the upright literal source raster.
- **Files modified:** `tests/installed-macos-host/main.m`.
- **Verification:** The full literal RGBA capture, transition-neighbor samples, upright orientation and RGB corruption control passed on the actual production view.
- **Committed in:** `1132a46`.

**2. [Rule 1 - Bug] Prevented a legacy CTest pass regex from masking a missing production marker.**
- **Found during:** Task 1 RED and implementation.
- **Issue:** Printing the legacy callback success line on the missing-production-marker branch could satisfy CTest's existing `PASS_REGULAR_EXPRESSION` despite the wrapper failure.
- **Fix:** Do not print the legacy result file on that failure path; missing production evidence now remains a failed target assertion.
- **Files modified:** `tests/installed-macos-host/run-native-smoke.sh`.
- **Verification:** The RED CTest report shows `native_window_smoke` failed for the missing marker; the valid production route and missing-marker controls passed in the final run.
- **Committed in:** `1132a46`.

**3. [Rule 1 - Bug] Matched exact marker parsing to CTest's numbered log lines.**
- **Found during:** Task 1.
- **Issue:** CTest prefixes nested output lines with a test number, so literal whole-line equality rejected a valid marker and fixtures that omitted the prefix did not exercise production formatting.
- **Fix:** Accept only the exact marker with the CTest numeric prefix, and model that prefix in synthetic validator controls.
- **Files modified:** `tests/installed-consumer/relocate-consumer.sh`, `cmake/CheckMacOSHostEvidence.cmake`.
- **Verification:** The valid relocated marker passed; digest-updated omitted and changed marker controls failed with their expected categories; `required_result_controls` passed.
- **Committed in:** `1132a46`.

**4. [Rule 1 - Bookkeeping] Corrected malformed plan-count prose from the roadmap progress updater.**
- **Found during:** Normal state and roadmap finalization.
- **Issue:** `roadmap.update-plan-progress 07` correctly found 7/7 plans and summaries and checked Plan 07-07, but left `7/7 plans executedd` and an obsolete “in progress” suffix in the human-readable line.
- **Fix:** Corrected the Phase 7 plan-count and verifier-open wording while retaining the 7/7 progress row and unchecked Phase 7 gate.
- **Files modified:** `.planning/ROADMAP.md`.
- **Verification:** Inspected the updated roadmap: all seven plan rows are checked, plan count is 7/7, Phase 7 remains unchecked pending verifier review, and Phase 8 remains `0/TBD` and not started; `git diff --check` passed.
- **Committed in:** Final plan metadata commit.

**Total deviations:** 3 correctness fixes and 1 bookkeeping correction. **Impact:** Each fixed a direct failure in the planned production evidence or its recorded plan state; no public API, dependency, or unrelated scope was added.

## Issues Encountered

- An initial sandboxed canonical attempt could not launch the existing AppKit app through LaunchServices. The authorized GUI-capable local run succeeded; no user-launched process was stopped.
- A small implementation syntax error was caught during the nested build and corrected before the GREEN commit.
- No hosted CI command was run; the local canonical command and its exact required-result route were used.

## User Setup Required

None. The smoke uses generated project-owned content and existing installed artifacts.

## CI Efficiency Review

The canonical check took 147.37 seconds end-to-end for this run; root CTest took 147.37 seconds, the generated corpus test about 38.85 seconds, and the relocated consumer about 30 seconds. The nine-test relocated host suite took 23 seconds. These checks cover separate obligations: generated core behavior, installed-package relocation, GUI presentation and child cleanup, and evidence-validator controls. No measured step was shown to be redundant, and no low-risk CI reduction that preserves those obligations was identified. No hosted workflow was changed or dispatched.

## Next Phase Readiness

G-07-1 now has automated production-view evidence and the plan is complete. Phase 7 is **not** marked verified; hand the updated evidence to the Phase 7 verifier. Phase 8 remains unplanned and was not started.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

## Self-Check: PASSED

The summary and all nine declared plan paths exist. RED, GREEN and task-2 commits `f2ed619`, `1132a46` and `963f22b` are ancestors of the current plan metadata commit point.
