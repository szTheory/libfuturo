---
phase: quick-261104-bj7
plan: "01"
subsystem: testing
tags: [macos, installed-consumer, timeout]
requires: []
provides:
  - A finite outer timeout for the relocated macOS-host CTest stage.
affects: [installed-macos-host, relocated-consumer]
actuals:
  tokens: 1800
  tasks: 1
  commits: 1
plan_head_before: 0129d407d1ad94098b007f0c77cd7072937f6ce8
plan_head_after: 0bd6c99711ec80f487d47a6ff9a3338e3c7f37a9
tech-stack:
  added: []
  patterns: [bounded-aggregate-test-stage]
key-files:
  created: []
  modified:
    - tests/installed-consumer/relocate-consumer.sh
key-decisions:
  - "Give the outer macOS-host stage 180 seconds, leaving 60 seconds beyond the longest nested 120-second test limit; keep nested test limits and cleanup behavior unchanged."
patterns-established:
  - "Treat the outer CTest timeout as an aggregate route bound, not as the sum of all nested test maxima."
requirements-completed: []
coverage:
  - id: T1
    description: "The relocated macOS-host stage has a finite 180-second timeout with at least 60 seconds beyond its longest nested limit."
    requirement: WR-01
    verification:
      - kind: static
        ref: "tests/installed-consumer/relocate-consumer.sh; tests/installed-macos-host/CMakeLists.txt"
        status: pass
    human_judgment: false
  - id: T2
    description: "Nested timeouts, process cleanup, and path restoration remain intact."
    requirement: WR-01
    verification:
      - kind: code-review
        ref: "git show --format= -- tests/installed-consumer/relocate-consumer.sh"
        status: pass
      - kind: unit
        ref: ".planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/canonical-check.log#process_tree_cleanup"
        status: pass
    human_judgment: false
  - id: T3
    description: "The canonical relocated installed-host route completes, including host_audio and later native-window checks."
    requirement: WR-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh -> build/check/required-results.tsv; build/check/relocation-reports/host-failures/libfuturo-relocate.UTw88j/macos-host.junit.xml"
        status: fail
    human_judgment: false
duration: "about 2 minutes for canonical check"
completed: 2026-11-04
status: partial
---

# Quick 261104-bj7 Summary

**The outer relocated macOS-host stage now allows 180 seconds, while its nested 120-second smoke and 90-second lifecycle limits remain unchanged.**

## Accomplishments

- Changed only the `macos-host` outer timeout in `tests/installed-consumer/relocate-consumer.sh` from 90 to 180 seconds and documented the 60-second margin above `native_window_smoke`'s 120-second limit.
- Preserved the nested CTest limits, process-group cleanup, cancellation handling, process-facts reporting, and isolation path restoration.
- The shell syntax check and the outer/nested timeout relationship assertions passed.

## Check Results

- The shell syntax check passed.
- The timeout relationship assertion passed: outer 180 seconds; `native_window_smoke` 120 seconds; `native_lifecycle` 90 seconds; margin 60 seconds.
- One `./scripts/check.sh` run completed in about 109 seconds and exited 1. Root CTest passed 29/30 tests; the required `installed_macos_host` result failed. The run then completed the relocated save/restart route successfully, but overall required-result validation reported two failed entries.
- The nested relocated host route passed `host_tracer`, then `host_timing` aborted during `AVAudioPlayerNode` initialization with AVFAudio `required condition is false: comp != nullptr`. `host_audio` and the native-window tests were not reached. The nested CTest exited with status 8, no signal, and no timeout.
- The generic process-tree cleanup control passed. No recorded run exercised the live `run_bounded` signal-cancellation transition, so that runtime branch remains unverified despite the relevant handler and restoration code being unchanged.
- The harness completed; the attributable test PID was absent afterward. No native-window test was launched.
- Fresh evidence: `.planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/canonical-check.log` and `.exit`; `build/check/required-results.tsv`; `build/check/ctest-results.junit.xml`; `build/check/relocation-reports/host-failures/libfuturo-relocate.UTw88j/`; and the passing save/restart report `build/check/relocation-reports/relocate-libfuturo-relocate.L3w2n9.txt`.

## Task Commit

- Code: `0bd6c99711ec80f487d47a6ff9a3338e3c7f37a9` (`fix(test): give relocated macOS host route bounded headroom`).

## Remaining Gap

The timeout relationship is corrected, but the canonical installed-host route remains incomplete because `host_timing` aborts before `host_audio` and native-window checks. The AVFAudio failure repeats the prior installed-host blocker and does not establish a regression from this timeout edit. Keep both this task and the earlier audio metadata task's full-route verification gap visible until the failure is isolated and the route completes.

The live signal-cancellation cleanup transition was not exercised by the canonical route; source review and the generic process-tree control do not establish that specific runtime path.

## Scope

No phase requirements, Phase 9 gate, public API, dependency, upstream repository, hosted CI, or unrelated working-tree files were changed.

## Self-Check

PASSED — the implementation, plan, summary, verification report, and state row are present. The timeout assertions and evidence are recorded with the remaining route and signal-path gaps stated explicitly.

---
*Quick task: 261104-bj7*
*Recorded: 2026-11-04*
