---
phase: quick-261104-dyr
plan: "01"
subsystem: testing
tags: [macos, installed-consumer, audio-metadata, cleanup]
requires: []
provides:
  - Real installed-core profile and result metadata refusal coverage through LFHostSession.
  - Ordered cleanup and PCM non-use assertions for positive and zero-sample invalid results.
affects: [HOST-05, installed-macos-host]
actuals:
  tokens: 8840
  tasks: 1
  commits: 1
commits: 1
plan_head_before: 53d22b22ccc9f1f1d4b46ee2606215c2d6c95df2
plan_head_after: cfd8238bae324bea3f9fb30fafab88237a716060
tech-stack:
  added: []
  patterns: [host_tracer-only compile-time injection, per-session one-shot mutation]
key-files:
  created:
    - tests/installed-macos-host/LFHostSessionTesting.h
  modified:
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/CMakeLists.txt
key-decisions:
  - Keep fault injection behind LF_HOST_SESSION_TESTING, defined only for host_tracer.
  - Assert the full supported metadata baseline before each test mutation.
  - Clear pending test callbacks after the rejected empty-path open to prevent retaining the session.
requirements-completed: [HOST-05]
coverage:
  - id: HOST-05-metadata-refusal
    description: "The real installed Muhtari session rejects unsupported profile and result audio metadata before host PCM use, with ordered cleanup and a passing unmutated control."
    requirement: HOST-05
    verification:
      - kind: unit
        ref: ".planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/focused-tracer-final.junit.xml#host_tracer"
        status: pass
      - kind: integration
        ref: ".planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/canonical/installed-host/ctest-junit.xml#host_tracer"
        status: pass
      - kind: static
        ref: ".planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/seam-confinement-final.txt"
        status: pass
    human_judgment: false
  - id: HOST-05-local-route
    description: "The single current-source canonical local route passed with fresh required-result and installed-host evidence."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: ".planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/canonical/required-results.tsv#installed_macos_host"
        status: pass
      - kind: integration
        ref: ".planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/canonical/verification-identity.txt"
        status: pass
    human_judgment: false
duration: "not measured"
completed: 2026-11-04
status: complete
---

# Quick 261104-dyr Summary

**The installed-core host tracer now proves that invalid audio metadata is rejected before PCM use and that session resources are released in order.**

## Accomplishments

- Added a compile-guarded private `LFHostSession` test seam. Per-instance callbacks mutate only metadata returned by the real `lf_get_profile` and `lf_advance` calls, before the production checks run. The testing macro is defined only for `host_tracer`.
- Added full test-local supported-baseline assertions for every profile and advance-result field checked by production. This isolates each audio-field mutation and fails visibly if unrelated metadata changes.
- Added real installed Muhtari cases for unsupported profile metadata, invalid result metadata with positive samples, invalid result metadata with zero samples, and an unmutated scheduling control. The failure cases verify the expected error, no PCM scheduling or frame/audio publication, and the expected one-time destruction and buffer-release ordering.
- Added an invalid-empty-path lifetime regression. The rejected open clears pending testing callbacks; the configured session then deallocates after the autorelease pool drains.
- Kept production validation, `LFHost.h`, the SDK, dependencies, supported tuple, and Phase 9 unchanged.

## Verification

- The final focused build of `host_tracer` and `installed_macos_host` passed. The final `host_tracer` CTest passed and emitted pass markers for all five new cases plus its existing real-core checks. Evidence: `focused-tracer-final.log` and `focused-tracer-final.junit.xml`.
- Target confinement checks passed: all six `host_tracer` compile records define `LF_HOST_SESSION_TESTING`; no other target does. The private selector is present in `host_tracer` and absent from `installed_macos_host`; `LFHost.h` has no diff. Evidence: `seam-confinement-final.txt`.
- The sole `./scripts/check.sh` run was executed outside the workspace sandbox and exited `0`. Root CTest passed 30/30 tests, and all 35 required results passed. The separate hosted-current-profile row remains explicitly unsupported for the selected Darwin/arm64 environment.
- The fresh relocated installed-host route passed all 12 nested CTests. Its tracer markers confirm the new profile, positive-result, zero-result, control, and lifetime cases. Nested CTest process facts record exit `0`, no signal, and no timeout. The native-window cleanup marker reports confirmed cleanup and scratch removal. A separate post-run process-table snapshot was not retained, so this summary makes no claim about other remaining descendants.
- Run-bound identity, fixture digest, focused imported archive digests, and route reports are retained under `canonical/` and in `focused-identity.txt`. See `261104-dyr-VERIFICATION.md` for the evidence map.

## Review and Deviations

Independent review findings were resolved before the final focused retest and canonical run: mutation callbacks now assert complete baselines, and rejected empty-path opens clear callbacks with a lifetime regression. The final review reported no blockers or warnings; its single informational note concerned a pre-existing unused helper. No plan deviation remains.

## Remaining Limits

This closes the task's session-level regression gap for the selected installed Muhtari/macOS route. It does not establish other host profiles, physical audio audibility, or Phase 9 acceptance. Phase 9 remains parked at its existing external receipt gate; unrelated signal-cancellation and hardware evidence remain unchanged.

## Task Commit

- `cfd8238bae324bea3f9fb30fafab88237a716060` — `test(quick-261104-dyr): exercise audio metadata refusal cleanup` (four source files only).
- The task SUMMARY and VERIFICATION, run evidence, plan, research, and review remain available for the Quick orchestrator's planning-artifact commit. STATE and the Quick registry were not changed.

## Self-Check: PASSED

- The four source files are present in the task commit; the commit contains no deletions.
- Focused and canonical evidence files are present and identify the passing run. `canonical-check.exit` contains `0`.
- No source changes were made after the canonical run. Unrelated untracked work remains untouched.

---
*Quick task: 261104-dyr*
*Recorded: 2026-11-04*
