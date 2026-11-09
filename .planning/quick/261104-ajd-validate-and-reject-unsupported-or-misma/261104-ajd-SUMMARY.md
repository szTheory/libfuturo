---
phase: quick-261104-ajd
plan: "01"
subsystem: testing
tags: [macos, audio-metadata, installed-consumer]
requires: []
provides:
  - Private exact audio tuple predicates shared by the installed macOS host and its tracer.
  - Profile and advance-result guards before host PCM consumption.
affects: [HOST-05, installed-macos-host]
actuals:
  tokens: 2159
  tasks: 1
  commits: 1
plan_head_before: bcbc4778497b71c589911f8c48120c5a35afe41d
plan_head_after: ec38140f15bbc361ab8bbb0c6b8c04266b70504c
tech-stack:
  added: []
  patterns: [consumer-local shared static-inline validation predicate]
key-files:
  created: [tests/installed-macos-host/LFHostAudioMetadata.h]
  modified:
    - tests/installed-macos-host/LFHostSessionTesting.h
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/LFHostTests.m
key-decisions:
  - "Accept only S16-native, interleaved, exactly 48000/1 Hz, mono audio metadata."
  - "Keep validation private to the installed host and preserve existing session cleanup paths."
patterns-established:
  - "Validate the full declared audio tuple before scheduling, copying, or publishing PCM."
requirements-completed: [HOST-05]
coverage:
  - id: D1
    description: "The host predicates reject unsupported tuple fields; current focused tracer accepts the supported real-core session and rejects an invalid steady result."
    requirement: HOST-05
    verification:
      - kind: unit
        ref: ".planning/workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/focused-tracer.junit.xml#host_tracer"
        status: pass
    human_judgment: false
  - id: D3
    description: "Profile, startup-result, and steady timer-result refusals reach cleanup without malformed PCM/frame publication; terminal stop, destruction, and release occur exactly once."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: ".planning/workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/focused-tracer.junit.xml#host_tracer"
        status: pass
    human_judgment: false
  - id: D2
    description: "The complete installed macOS host route and established audio-output checks complete successfully."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: ".planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md#installed-host-route"
        status: pass
    human_judgment: false
duration: "not measured"
completed: 2026-11-04
status: complete
---

# Quick 261104-ajd Summary

**Private audio metadata predicates reject unsupported and mismatched profile/result tuples before the host consumes PCM.**

## Accomplishments

- Added one shared exact-tuple predicate for S16-native, interleaved, 48000/1 Hz mono audio and null-safe profile/result wrappers.
- Added deterministic positive and negative cases for encoding, layout, rate numerator, rate denominator, channel count, alternate 96000/2 representation, profile/result mismatches, and a zero-sample invalid result.
- Guarded the profile before content loading and output allocation, and guarded every successful advance before audio scheduling, PCM copies, frame construction, or publication.
- Reviewed both `advanceOne` callers: startup and steady-update failures call the existing `stopWithCompletion` path. The validation rejection also retains the balanced advance-finished observer notification.

## Verification

- **RED:** `ctest --test-dir build/check -R '^installed_macos_host$' --output-on-failure --no-tests=error` exited 8 because the target assertion reported `audio metadata accepted unsupported profile.rate-numerator-zero=0`. This was the intended failure for the missing tuple validation; captured under `build/check/relocation-reports/host-failures/libfuturo-relocate.Kv8qsU/`.
- **Tracer:** In the final canonical run, `host_tracer` passed. Its stable marker is emitted only after the metadata matrix and existing pinned real-core assertions pass, including startup PCM, steady PCM, frame immutability, capacity, serialization, and one-time destruction.
- **Historical canonical check:** the saved `./scripts/check.sh` run exited 1. Root CTest passed 29/30 tests; `installed_macos_host` failed because nested `host_timing` aborted while `LFAudioOutput` initialized `AVAudioPlayerNode`, with AVFAudio reporting `required condition is false: comp != nullptr`. That failed run and its evidence remain unchanged under the original task record and `build/check/relocation-reports/host-failures/libfuturo-relocate.5rPVET/`.
- **Dated reconciliation (2026-11-04):** the sole full canonical run for quick task 261104-cop exited 0 outside the workspace sandbox. Root CTest passed 30/30 and all 35 required results passed; relocated installed-host run `libfuturo-relocate.gg2LWQ` passed all 12 nested checks, including `host_audio`, native-window smoke/cleanup, open retry, and lifecycle. The audio system-path marker reported validated format/completion, `dataPlayedBack=1`, player stop, and engine stop. See the [retained COP run evidence](../261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md#installed-host-route); the earlier failure remains historical.
- **Focused steady-path follow-up (2026-11-09):** a current-source `host_tracer` built against the retained installed API 7 libraries passed all metadata/session scenarios. The new controlled-clock case proves successful startup, malformed positive-sample steady-result refusal, no post-error audio/frame observer publication, automatic cleanup before explicit stop, and exactly-once terminal stop/destroy/release after a post-stop timer and explicit stop. It reports no `NSError` from steady failure because the current host API has no such callback. See the machine-state Quick's focused JUnit, log, and [source/input identities](../../workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/evidence/identities.md).
- **Negative control:** a temporary test-build-only bypass of the result guard only while `_timerStarted` made the new steady case fail after observing an extra schedule and frame publication. The bypass was restored before the final successful build/run; see `steady-guard-bypass.log` in the machine-state Quick evidence.

## Task Commits

- Code: `ec38140f15bbc361ab8bbb0c6b8c04266b70504c` (`fix(host): validate audio metadata before PCM use`).
- Follow-up test seam and steady-result tracer: `2c3462e` (`test(quick-261109-ela-01): cover steady metadata refusal cleanup`).
- The focused logs and identities are retained with the follow-up evidence; the AJD records are being committed with this reconciliation.

## Issues Encountered

The earlier installed-host run failed because AVFAudio could not initialize its player component in `host_timing`; the later outside-sandbox canonical route passed without source changes, matching the resolved sandbox-boundary diagnosis. The current Quick did not rerun the full canonical route or system audio playback; it closed the agent-testable steady metadata refusal and cleanup gap.

## Scope and Authority

No public header, ABI, dependency, `LFAudioOutput`, Phase 9 position, requirement, gate, or external evidence was changed. Existing unrelated working-tree changes were left untouched.

## Self-Check: PASSED

- The summary and all four current source/test files exist.
- The original implementation remains unchanged; the follow-up commit is limited to the test seam, tracer, and focused evidence.
- The follow-up code commit is `2c3462e`; unrelated pre-existing files remain unstaged.

---
*Quick task: 261104-ajd*
*Reconciled: 2026-11-09; original implementation recorded 2026-11-04*
