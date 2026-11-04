---
phase: quick-261104-mjg
plan: "01"
subsystem: native-macos-host
tags: [appkit, accessibility, window-sizing, menu-validation, scheduler-retry]
requires: []
provides:
  - Generation-aware native content status and accessibility announcement submissions.
  - One shared Open eligibility rule for the button, menu item, and Command-O.
  - A usable attached-window minimum enforced by the production resize delegate.
  - Accurate playback-start failure recovery and a bounded retry regression journey.
affects: [native-macos-host, HOST-02, HOST-03, HOST-06, HOST-07]
actuals:
  tokens: 58754
  tasks: 3
  commits: 3
plan_head_before: 93d6554e87cb50e91af6cb8e31a82deb99c5e3fb
plan_head_after: 5b09daf82fb0b8d3ca13a02c51fd9aa6139a98d4

tech-stack:
  added: []
  patterns:
    - AppKit window title and accessibility notifications update only for meaningful current-generation state changes.
    - Native menu validation, button eligibility, and defensive action checks share one predicate.
    - A production window-resize delegate clamps frame proposals against a content-area minimum.
key-files:
  created:
    - .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/261104-mjg-SUMMARY.md
    - .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.junit.xml
    - .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/package-resolution.txt
    - .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/source-identity.txt
  modified:
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/run-native-open-retry.sh
    - tests/installed-macos-host/run-native-lifecycle.sh
    - tests/installed-macos-host/CMakeLists.txt
    - docs/native-macos-host.md
key-decisions:
  - Keep status in the window title and meaningful accessibility announcements; do not announce every frame.
  - Keep loading active until the current session's first frame is presented; ignore callbacks from replaced or closing sessions.
  - Preserve contentMinSize, but clamp resize proposals in windowWillResize because this runtime let direct setContentSize calls bypass the stored minimum.
  - Verify disabled Command-O by action and panel-request counters because AppKit consumes the key equivalent even when it does not dispatch the disabled item.
patterns-established:
  - Guard host UI changes by both active session identity and content attempt/generation.
  - Native retry tests require one final aggregate marker after all journey and process-exit checks pass.
requirements-completed: [HOST-02, HOST-03, HOST-06, HOST-07]
coverage:
  - id: D1
    description: The native window shows no-content, opening, and current-generation ready status, and submits accessibility announcements only on meaningful transitions.
    requirement: HOST-02
    verification:
      - kind: integration
        ref: .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.junit.xml#native_open_retry
        status: pass
    human_judgment: false
  - id: D2
    description: Open button, File menu item, and Command-O agree; disabled dispatch changes neither action/panel counts nor the active panel.
    requirement: HOST-02
    verification:
      - kind: integration
        ref: .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.junit.xml#native_open_retry
        status: pass
    human_judgment: false
  - id: D3
    description: The attached production window's resize callback clamps to a minimum that preserves the 320 by 242 display and the full controller legend without overlap.
    requirement: HOST-03
    verification:
      - kind: integration
        ref: .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.junit.xml#native_open_retry
        status: pass
    human_judgment: false
  - id: D4
    description: A real scheduler overflow cleans up before playback-specific error feedback, then permits a successful native retry and close.
    requirement: HOST-06
    verification:
      - kind: integration
        ref: .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.junit.xml#native_open_retry
        status: pass
      - kind: integration
        ref: .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.junit.xml#native_lifecycle
        status: pass
    human_judgment: false
duration: 63min
completed: 2026-11-04
status: complete
---

# Phase quick-261104-mjg Plan 01: Native host loading, menu, and window polish Summary

**The AppKit host now reports generation-aware content state, shares Open eligibility across native commands, preserves its usable window layout, and recovers from scheduler refusal.**

## Performance

- **Duration:** about 63 minutes from the first retained behavioral red run to summary creation
- **Started:** 2026-11-04 21:47 UTC
- **Completed:** 2026-11-04 22:50 UTC
- **Tasks:** 3
- **Implementation/doc files modified:** 5

## Accomplishments

- Added no-content, opening, and first-presented ready states to the native window title and accessible title. State updates and announcement submissions are guarded by active session, content attempt, and generation. Existing controller help and game presentation remain in place.
- Unified the Open button, native menu validation, keyboard equivalent availability, and defensive action guard. The disabled Command-O test checks that no action or panel request is dispatched and the active panel remains unchanged.
- Disabled Open immediately when shutdown drain begins; the lifecycle journey holds a guest call in flight and confirms the button/menu and Cmd+O are unavailable until close proceeds.
- Added the derived 408 × 302 point content minimum and an explicit `windowWillResize:toSize:` clamp. The production-window check confirms a 320 × 242 display viewport, the full 276-point legend, and separated Open control at the supported minimum.
- Classified scheduler/advance startup failures as playback errors, retained content-specific load errors, and exercised a real checked scheduler overflow followed by cleanup, dismissal, and successful retry.
- Kept the work in five host/test/documentation files with no new dependencies, public API, or Nesturbator/Phase 9 changes. Captured source diff, fixture digest, imported archive identities, focused CTest/JUnit results, and the runtime sizing diagnostic alongside this summary.

## Verification

- Fresh worktree-local SDK configure/build/install, generated fixture, installed-host configure, and installed consumer build passed.
- Final sequential CTest trio passed: `native_window_smoke`, `native_open_retry`, and `native_lifecycle` (3 passed, 0 skipped). The passing records are in `final-native.log` and `final-native.junit.xml`; the JUnit output includes the production pixel/audio marker, all three native retry result lines and the aggregate UI marker, plus all lifecycle close/drain markers.
- After independent code review and two targeted fixes, the final sequential trio passed again (3 passed, 0 failed, 0 skipped) in 20.14 seconds. Current evidence is `post-review-final-native.log` and `post-review-final-native.junit.xml`.
- Independent code review findings CR-01 and WR-01 were fixed in commits `554bbe0` and `5b09daf`; details and focused checks are in `261104-mjg-REVIEW.md` and `261104-mjg-REVIEW-FIX.md`.
- GSD verification passed all 5 plan must-haves in `261104-mjg-VERIFICATION.md`; the pointer-drag and spoken VoiceOver limits remain explicit.
- `git diff --check` passed for source and documents. The archived source patch itself is excluded from that whitespace check because patch context intentionally retains source whitespace. Both modified shell scripts pass `sh -n`.
- The tests' own bounded supervisors confirmed attributable app exits before proceeding and before printing the aggregate marker. A separate `pgrep` process-list request failed because the macOS `sysmond` service was unavailable, so no machine-wide process inventory is claimed.

## Decisions and Runtime Finding

The minimum uses 408 × 302 content points: the measured controller legend needs 276 points, and the existing footer allowance sets the width; the height reserves 242 display points plus the current layout spacing. The AppKit callback returns a minimum frame of 408 × 334, which produces the required content size on the visible attached production window.

This macOS runtime allowed a direct `setContentSize:` call to shrink both the production window and a separate plain titled `NSWindow` below their stored `contentMinSize`. The production resize delegate now clamps proposed frames and its callback is exercised on the attached window. The test does not claim that a pointer-driven resize gesture was performed. Full before/after values are in `task2-minimum-diagnostic.log` and `plain-window-probe.txt`; the plan and research record this runtime discrepancy.

## Deviations from Plan

1. **Runtime sizing adaptation:** The plan assumed AppKit would enforce `contentMinSize` for direct programmatic sizing. The visible host and plain-window probe both disproved that on this runtime. Kept the content minimum and added the production resize callback clamp; the attached-window geometry assertion now invokes that callback and checks its applied result.
2. **Native keyboard semantics:** `performKeyEquivalent:` can report the disabled Command-O as handled without dispatching the disabled item. Replaced the overly strict return-value expectation with action/panel counters and active-panel identity checks, which prove the required no-dispatch behavior.
3. **Geometry assertion correction:** AppKit's content coordinates grow upward. Corrected the legend/display separation assertion to compare their actual vertical extents.
4. **Lifecycle test bookkeeping:** The close-during-load branch returned before setting the test-only error-suppression result. Moved that bookkeeping before return while preserving shutdown alert suppression; the isolated lifecycle test and final trio pass.
5. **Review fix CR-01:** Close now refreshes Open eligibility immediately after setting `_closeRequested`; a new held-drain test proves the button/menu/shortcut stay unavailable until drain completes.
6. **Review fix WR-01:** The retry runner prints the scheduler journey's progress file from its failure trap.

The three planned tasks are integrated in commit `86791c1` because their production state and native retry harness changes share the same AppKit delegate and journey. The summary is in `307d040`; review fixes are in `554bbe0` and `5b09daf`.

## Evidence and Limits

- `post-review-final-native.junit.xml` is the latest 3-test result after all review fixes. `final-native.junit.xml` is the pre-review result. `final-open-retry2.junit.xml` captures the minimum geometry marker before a later, subsequently corrected keyboard-return assertion failed; the current final trio reruns and passes the full journey.
- `task1-red-evidence.json` records the behavioral red result before implementation; intermediate failures remain preserved alongside their passing retests.
- Accessibility notification submission is verified; spoken VoiceOver output and subjective UI preference were not measured.
- No full canonical `./scripts/check.sh`, hosted CI, hardware check, Nesturbator operation, release qualification, or Phase 9 gate change was performed.
- Independent post-execution review found two issues; both are fixed and verified. The review/fix reports and the passing 5/5 goal-verification report are retained in this task folder.

## User Setup Required

None.

## Next Phase Readiness

The bounded host polish is implemented and has fresh focused native evidence after review fixes. Phase 9 remains parked on its existing Nesturbator release-bound evidence gate. The Quick orchestrator should finish GSD verification and worktree-local bookkeeping; this summary does not authorize a new phase or upstream operation.

---
*Plan: quick-261104-mjg-01*
*Completed: 2026-11-04*

## Self-Check: PASSED

- Summary, final JUnit, package-resolution, fixture, source identity/diff, and runtime sizing evidence exist in this task folder.
- Implementation commit `86791c1` is an ancestor of the worktree HEAD.
- The final JUnit file has three named native tests, zero failures, and zero skips.
