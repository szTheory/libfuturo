---
phase: a78-and-dmg-in-one-macos-player
plan: "05-05"
subsystem: runtime
tags: [macos, objective-c, session, dmg, run-result]

# Dependency graph
requires:
  - phase: "04"
    provides: [Pinned GabbaBoy DMG profile and generated STOP fixture]
provides:
  - Profile-aware run-result validation before audio scheduling or frame publication.
  - Separate accepted DMG completed-halt and zero-work-wait paths.
affects: [05-06, macos-player, phase-05-verification]

# Actuals; approximate because both owned files contained earlier shared-worktree edits.
actuals:
  tokens: 6600
  tasks: 2
  commits: 0

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Mutate one field of a real installed SDK result at a time before the host acceptance boundary.
    - Keep zero-work DMG STOP validation separate from completed-frame validation.

key-files:
  created: [05-05-SUMMARY.md]
  modified:
    - src/macos-host/LFHostSession.m
    - tests/installed-macos-host/LFHostTests.m

key-decisions:
  - "Completed frames accept LF_STOP_BUDGET_REACHED for either profile and LF_STOP_CORE_HALTED only for DMG."
  - "The DMG zero-work halt requires sampled_buttons to be zero and emits neither audio nor a frame."

patterns-established:
  - "Validate sampled input against the exact mask submitted for that advance before native side effects."
  - "Use installed SDK mutation seams to distinguish rejection, accepted DMG halt, and resumable no-work wait."

requirements-completed: [HOST-05, HOST-06, HOST-07, HOST-08, HOST-09, REG-02]
coverage:
  - id: D1
    description: "Reject contradictory stop reasons and sampled input before audio scheduling or frame publication."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "ctest --test-dir build/macos-player -R '^host_tracer$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "Preserve valid DMG completed-halt output and reject a mismatched sampled mask."
    requirement: HOST-06
    verification:
      - kind: integration
        ref: "ctest --test-dir build/macos-player -R '^host_dmg_session$'"
        status: pass
    human_judgment: false
  - id: D3
    description: "Keep the natural DMG zero-work STOP output-free, preserve its state while waiting, and resume after input wake."
    requirement: HOST-07
    verification:
      - kind: integration
        ref: "ctest --test-dir build/macos-player -R '^host_dmg_session$'"
        status: pass
    human_judgment: false

# Metrics
duration: 20min
completed: 2026-11-20
status: complete
---

# Phase 5 Plan 05 Summary

**Profile-aware result checks stop contradictory SDK metadata before native output while preserving both valid DMG STOP behaviors.**

## Performance

- **Duration:** Approximately 20 minutes; the exact start time was not captured.
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- Require a completed core result to report an allowed stop reason and the exact input mask submitted for that advance before scheduling audio or publishing its frame.
- Preserve `LF_STOP_CORE_HALTED` for a completed DMG frame, while keeping the zero-work DMG halt as a separate, output-free, resumable wait that requires `sampled_buttons == 0`.
- Add isolated A78 controls for rejected, core-halted, unknown stop reasons and mismatched sampled buttons; add DMG controls for a valid completed halt and mismatched sampled input.
- Extend the generated DMG STOP fixture check to assert the no-output wait, held-input behavior, state preservation, and recovery after release/press wake.

## Task Commits

No commits were created. The shared worktree contains unrelated active edits and `.git` is read-only in this environment; the plan, source, tests, and evidence remain saved locally.

## Files Created/Modified

- `src/macos-host/LFHostSession.m` — validates profile-specific stop metadata and sampled input before native output.
- `tests/installed-macos-host/LFHostTests.m` — adds result mutations and DMG STOP/wake assertions.
- `05-05-SUMMARY.md` — records this plan's implementation and verification.

## Decisions Made

- Completed frames accept `LF_STOP_BUDGET_REACHED` for both profiles. Only DMG may complete a frame with `LF_STOP_CORE_HALTED`.
- A zero-work DMG halt is valid only with no sampled buttons, no media output, and unchanged progress; existing timing can later resume the session.

## Deviations from Plan

None. The sandboxed AVFAudio initialization failure was followed by one exact-target run outside the restricted sandbox, as required by the workstream's native-check guidance.

## Issues Encountered

- The first targeted `host_dmg_session` run aborted while constructing AVFAudio inside the restricted sandbox, before test assertions. The same exact target passed outside the restriction, identifying an environment limitation rather than a product failure.
- The first five-test run exposed an assertion that treated a nil pre-STOP frame as data. The generated fixture halts before its first completed frame; the assertion was corrected to require the nil frame and unchanged sequence to remain unchanged. The focused rerun passed.

## Test Evidence

- Red evidence: a real A78 result changed only to `LF_STOP_REJECTED` still scheduled PCM and published a frame before the guard change; the focused pre-fix `host_tracer` failure recorded that path.
- Final build: `cmake --build build/macos-player --target host_tracer host_timing host_audio --parallel 2` passed.
- Final focused set: `./scripts/check-macos-player.sh --tests '^(host_tracer|host_dmg_session|host_timing|host_audio|host_dmg_audio)$'` passed 5/5 outside the restricted sandbox.
- `git diff --check` passed. The phase-wide suite and full-screen UI journeys were not rerun.

## Next Phase Readiness

Plan 05-06 remains before Phase 5 can close. It owns production alert, accessibility, retry, input cleanup, and close/quit behavior. Phase 6 remains gated on the repaired Phase 5 security audit and verifier.

---
*Phase: a78-and-dmg-in-one-macos-player*
*Completed: 2026-11-20*

## Self-Check: PASSED

- The summary and both files listed under `key-files.modified` exist.
- The focused CTest evidence is recorded above; no commit hashes are claimed.
