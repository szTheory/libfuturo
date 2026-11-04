---
phase: quick-261104-mjg
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/run-native-open-retry.sh
  - tests/installed-macos-host/CMakeLists.txt
  - docs/native-macos-host.md
autonomous: true
requirements: [HOST-02, HOST-03, HOST-06, HOST-07]
estimate:
  tokens: 22000
  raw_tokens: 44000
  tasks: 3
  confidence: med
must_haves:
  truths:
    - The native window visibly and accessibly distinguishes no content, opening content, and a current content generation whose first frame has been presented; the controller legend remains available.
    - Open button, File > Open, and Cmd+O use one availability rule through opening, modal sheets, errors, ready state, and close; unavailable commands cannot create another panel.
    - The smallest supported content area keeps the complete controller legend and Open button separate and leaves at least a 320 by 242 display viewport.
    - Content read/load failure and playback startup failure have accurate distinct alerts; scheduler refusal is followed by complete cleanup and successful retry.
    - Focused checks execute the changed installed native host, establish attributable process/window exit, and preserve the stopped Phase 9 boundary.
  artifacts:
    - path: tests/installed-macos-host/main.m
      provides: Generation-aware content feedback, AppKit action validation, derived content minimum, accurate startup errors, and focused native assertions
    - path: tests/installed-macos-host/run-native-open-retry.sh
      provides: Bounded native feedback/action/geometry and playback-refusal/retry journeys with attributable cleanup
    - path: tests/installed-macos-host/CMakeLists.txt
      provides: Native retry completion oracle requiring the final aggregate harness marker
    - path: docs/native-macos-host.md
      provides: Current user-visible states, action availability, minimum-size policy, and error recovery
  key_links:
    - from: tests/installed-macos-host/main.m
      to: LFHostView.presentationHandler
      via: Current-session and generation checks publish ready only after completed first presentation and reject obsolete callbacks
    - from: tests/installed-macos-host/main.m
      to: NSMenuItemValidation and NSButton.enabled
      via: One canOpenContent predicate controls native menu validation, keyboard equivalents, and the button
    - from: tests/installed-macos-host/main.m
      to: LFHostSession.startSteadyUpdatesWithCompletion
      via: Session-identity guarded completion classifies a real scheduler refusal and preserves retry after teardown
    - from: tests/installed-macos-host/run-native-open-retry.sh
      to: tests/installed-macos-host/CMakeLists.txt
      via: Final aggregate success marker appears only after every required journey and test process has exited
---

<objective>
Make the existing native host explain its content state, honor native Open command availability, remain usable at its smallest supported size, and distinguish playback startup failure from content rejection.

Purpose: finish the approved advisory macOS host improvements while the Nesturbator release gate remains parked.
Output: four host/test/documentation files plus task-local focused evidence. These are follow-ups supporting the archived HOST requirements; this Quick does not reopen v1.2 or plan Phase 9.
</objective>

<execution_context>
@$HOME/.codex/gsd-core/workflows/execute-plan.md
@$HOME/.codex/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.planning/WORKFLOW.md
@.planning/skills/libfuturo-workflow/SKILL.md
@.planning/STATE.md
@.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/261104-mjg-CONTEXT.md
@.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/261104-mjg-RESEARCH.md
@.planning/debug/resolved/host-timing-avfaudio-comp-null.md
@tests/installed-macos-host/main.m
@tests/installed-macos-host/LFHost.h
@tests/installed-macos-host/LFHostSession.m
@tests/installed-macos-host/run-native-open-retry.sh
@tests/installed-macos-host/CMakeLists.txt
@docs/native-macos-host.md

Run every operation from the selected isolated worktree. All body paths below are relative to that checkout root; $PWD is resolved there at execution time. Do not reuse the primary checkout's build directories or prebuilt executable. This worktree has no assumed build output: create a fresh focused SDK build, install prefix, generated fixture, and installed-host consumer below. Public pinned dependency acquisition is permitted; sibling repositories and upstream operations are not.

Discovery is complete from the task research plus current source inspection. Existing AppKit, session-clock injection, smoke CLI, generated fixture, and installed-consumer patterns suffice. No dependency or new public API is needed. The graph is disabled and no project codebase map or project skill directory exists; the configured project workflow skill applies.

Context has no authored D-number labels. This plan uses aliases solely for coverage: D-01 = content/loading feedback and generation safety; D-02 = Open availability/native retry; D-03 = supported minimum content size with existing layout; D-04 = accurate playback startup errors and recovery; D-05 = focused independent scope and no additional controls/dependencies. These aliases do not change the accepted decisions.

Implementation choices: use the window title for visible content state, the window's accessible title plus meaningful AppKit accessibility announcements for accessible state, and keep the existing controller label intact. Derive minimum content width from the larger of the 320-wide display plus 24 points of margins and the measured controller legend fitting width plus the existing 132-point footer allowance; minimum content height is 242 + 60 points. Measure using the actual label font. This directly fits the current manual layout and does not add another layout system.

Native audio/component initialization is already diagnosed as unavailable inside the workspace sandbox. Run the final native-window/audio-backed checks through exec_command's require_escalated path, shell=/bin/bash and login=false. Do not first repeat the known sandbox failure. If automatic approval rejects that narrow local check, preserve the denial and report the unrun acceptance gap. This task authorizes focused native checks and bounded diagnosed retests, not a canonical ./scripts/check.sh execution, hosted CI, hardware evidence or upstream qualification.
</context>

<tasks>
<task type="tracer" tdd="true">
  <name>Show current content feedback and validate Open through the real native retry journey</name>
  <files>tests/installed-macos-host/main.m, tests/installed-macos-host/run-native-open-retry.sh, tests/installed-macos-host/CMakeLists.txt</files>
  <behavior>
    - The initial window has a visible and accessible no-content state; canceling its initial picker preserves that state and existing idle/no-core-work behavior.
    - Selecting content changes feedback to opening before asynchronous work begins. Successful load completion alone does not publish ready. The first completed presentation of the active session/generation publishes ready once and includes only the selected basename; later frames do not repeat announcements.
    - A stale frame/presentation or scheduler completion from a replaced/closing session cannot change title, state, action availability or alerts for the current session. Opening another item resets ready state before its asynchronous work starts.
    - Button and menu validation agree while opening, ready, in the Open sheet, in an error sheet and during close. A real Cmd+O key-equivalent dispatch while unavailable creates no additional sheet or selection; an enabled dispatch opens the expected native sheet.
  </behavior>
  <action>
    Implement D-01, D-02 and D-05 through the existing delegate and smoke modes. First add focused assertions to the native panel/CLI retry journeys so the pre-change behavior fails for missing feedback or menu validation; record a behavioral failure rather than using a compile failure as red evidence. Preserve the existing cleanup and session-count oracles.

    Add a private explicit content-feedback state and one main-thread method that updates the window title and posts an accessibility announcement only for a meaningful state change. Use concise no-content, opening and ready text; ready may include path.lastPathComponent only. The existing legend, display accessibility help, colors and presentation remain intact. Associate pending/ready feedback with the active open/session generation. Put ready at the already guarded LFHostView completed-presentation boundary, never merely in open completion. Account for either ordering of successful open completion and first presentation so one cannot regress the other's state. On a new open or failure, invalidate previous readiness before any old asynchronous callback can run.

    Extract canOpenContent as the sole predicate for the button, NSMenuItemValidation validateMenuItem:, and the defensive showOpenPanel guard. Include opening feedback until first presentation, _opening where still needed for session work, closing, Open sheet, and error sheet. Conform the delegate to NSMenuItemValidation and return the shared predicate for openContent:, preserving normal validation for any other command. Let AppKit validate native menu keyboard equivalents; do not maintain a separate menu-enabled truth. Refresh the button and any necessary menu validation when eligibility changes. Keep defensive guards for direct/stale action dispatch.

    Capture the session and relevant generation when starting steady updates. Ignore its completion after replacement or close before presenting errors or changing feedback; weak-self alone is insufficient. Keep the existing view/session callback guards. Prefer small private methods that smoke code can drive through the same production path. Add no global swizzling or broad runtime fault mechanism.

    Extend the existing test-only panel/CLI paths to inspect actual NSWindow title/accessibility title, meaningful announcement submissions through the real helper, button state and actual menu validation. Exercise Cmd+O through the menu's performKeyEquivalent: with an appropriate command-modified NSEvent, rather than proving only the defensive action guard. Record ready transition count and presentation/order facts, and attempt an obsolete presentation/completion through the same guarded helper to prove that it cannot overwrite current feedback. Do not claim that an announcement submission proves audible VoiceOver output.

    Preserve both existing retry result lines consumed elsewhere. Have run-native-open-retry.sh print a new final aggregate marker, native_host_ui: result=pass, only after its required journeys and attributable child exits succeed. Change native_open_retry's PASS_REGULAR_EXPRESSION to that final marker so an early successful CLI result cannot hide failure in a later journey. Add focused detail lines without weakening established markers or increasing the 60-second CTest limit. Bound each journey's result wait to 14 seconds and attributable app-exit wait to 2 seconds: all three journeys then have a 48-second maximum, leaving 12 seconds for script setup and process overhead. Keep cleanup immediate on any failure. Assert the marker's control flow: any failed assertion or still-live attributable app prevents the final marker.

    Create the focused build/install/fixture exactly with verify commands, sequentially stopping on error. The fixture uses the existing --emit-fixture path and its known digest; no game ROM is needed. Retain source identity/diff, fixture digest, package-resolution.txt and the actual imported archive identities alongside the task's focused evidence. No full route is required to validate this UI slice.
  </action>
  <verify>
    <automated>cmake -S . -B build/quick-261104-mjg-sdk -DCMAKE_BUILD_TYPE=Debug -DCMAKE_OSX_ARCHITECTURES=arm64 -DLIBFUTURO_ENABLE_MUHTARI=ON
cmake --build build/quick-261104-mjg-sdk --target libfuturo muhtari_session --parallel 2
cmake --install build/quick-261104-mjg-sdk --prefix build/quick-261104-mjg-prefix
build/quick-261104-mjg-sdk/muhtari_session --emit-fixture build/quick-261104-mjg-diagnostic.a78
cmake -S tests/installed-macos-host -B build/quick-261104-mjg-host -DCMAKE_BUILD_TYPE=Debug -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DEXPECTED_INSTALL_PREFIX="$PWD/build/quick-261104-mjg-prefix" -DMUHTARI_FIXTURE_PATH="$PWD/build/quick-261104-mjg-diagnostic.a78" -DMUHTARI_ORACLE_INCLUDE_DIR="$PWD/tests/installed-consumer"
cmake --build build/quick-261104-mjg-host --target installed_macos_host --parallel 2
ctest --test-dir build/quick-261104-mjg-host -R '^native_open_retry$' --output-on-failure --no-tests=error --output-log "$PWD/.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/task1-native.log" --output-junit "$PWD/.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/task1-native.junit.xml"</automated>
    Setup commands can exceed the short native check; they build only the required SDK/fixture/host. Native retry retains its 60-second timeout and audio remains disabled in these existing scripted retry modes. Preserve the failing red result separately before the passing run. Check each command status independently.
  </verify>
  <done>No-content/opening/ready and meaningful accessibility submissions follow the active presentation lifecycle. Button/menu/Cmd+O agree through the real modal/retry route, obsolete callbacks have a negative control, existing retry results remain valid, and the final aggregate marker is gated on complete process exit.</done>
</task>

<task type="auto" tdd="true">
  <name>Keep the display and complete footer usable at the supported content minimum</name>
  <files>tests/installed-macos-host/main.m, docs/native-macos-host.md</files>
  <behavior>
    - The window's contentMinSize is the derived width described in context and height 302 points, using the actual legend's fitting width rather than a guessed string width.
    - At that enforced content size the display bounds are at least 320 by 242 points; the complete legend fits, its bounds and the Open button remain inside the content area, and neither overlaps the other or the display.
    - The production window resize delegate clamps a below-minimum proposed frame to the derived supported minimum, and the attached content view reaches that geometry. A direct programmatic `setContentSize:` probe is diagnostic only and does not stand in for a user resize.
    - The normal frame/presentation/retry journey still succeeds while the window is at the supported minimum.
  </behavior>
  <action>
    Implement D-03 and preserve D-01/D-02/D-05. Add the geometry assertions first in the existing native retry test path. Set contentMinSize after the label's final font/string exist, using ceil(fittingSize.width) plus the current footer allowance and the display/margin minimum. Use AppKit content coordinates. Keep initial window size, existing view placement/autoresizing, palette, and raster ratio behavior.

    In the scripted test path, retain the direct below-minimum `setContentSize:` probe to capture the runtime discrepancy, then invoke the production `windowWillResize:toSize:` callback with a below-minimum proposed frame on the same visible, attached window and apply its returned frame. Inspect actual content bounds plus child frames, including full legend fitting extent and separation. Leave a successful diagnostic retry at the supported minimum until its current-generation frame has actually presented. Report the derived minimum and actual tested geometry in a concise focused detail marker; the normal aggregate cannot pass if any geometry or presentation assertion fails. Avoid testing only the stored contentMinSize property or a detached replacement view, and do not describe direct programmatic sizing as a user drag.

    Update docs/native-macos-host.md with the title/accessibility state behavior, Open availability and minimum-size policy, explaining that the controller legend stays visible. Keep the user-facing description concise and aligned with the actual supported layout. Preserve the existing evidence limits.
  </action>
  <verify>
    <automated>cmake --build build/quick-261104-mjg-host --target installed_macos_host --parallel 2
ctest --test-dir build/quick-261104-mjg-host -R '^native_open_retry$' --output-on-failure --no-tests=error --output-log "$PWD/.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/task2-minimum.log" --output-junit "$PWD/.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/task2-minimum.junit.xml"</automated>
    Run sequentially and inspect the actual delegate-clamp geometry marker, successful first presentation and attributable process exit. The test also documents that this runtime lets a direct `setContentSize:` call bypass `contentMinSize`; an independent plain titled window probe confirmed the same behavior. No actual pointer drag, audio qualification or hardware qualification is claimed by this geometry check.
  </verify>
  <done>The production resize delegate clamps below-minimum frame proposals to the derived usable minimum; the attached production view presents at that size with an unclipped, nonoverlapping footer, and documentation describes the shipped behavior.</done>
</task>

<task type="auto" tdd="true">
  <name>Recover from an actual playback-start refusal with accurate feedback</name>
  <files>tests/installed-macos-host/main.m, tests/installed-macos-host/run-native-open-retry.sh, docs/native-macos-host.md</files>
  <behavior>
    - Reader/load failures retain content-specific recovery copy. Advance/scheduler startup failures say playback could not start and explain that another Open attempt is available after dismissal; no alert includes a full content path.
    - A deterministic session-clock overflow causes real startSteadyUpdatesWithCompletion: to return LFHostSessionErrorScheduler after its existing stop/cleanup, and the displayed alert is the playback variant.
    - The failing session is destroyed once and drained before retry. After dismissal the button/menu are available, a second normal session presents successfully, feedback becomes ready for that session only, and both test app instances exit.
  </behavior>
  <action>
    Implement D-04, expanding the tracer's D-01/D-02 error states. Classify error domain/code before selecting copy: Reader and Load describe content rejection; Advance and Scheduler describe playback startup; other setup/resource errors use session-start copy without suggesting that the file is unsupported. Use neutral recovery wording and the existing OK/Open path. Publish a non-ready feedback state after failure, preserve cleanup-first behavior, and announce the meaningful failure once. Keep error recovery available after alert dismissal; do not add audio controls.

    Extend main.m's existing bounded private smoke CLI with a playback-refusal/retry mode, accepted only with a supplied content path, result path and valid retry configuration. Reuse the existing LFHostClock initializer injection: for the first designated test session supply a constant UINT64_MAX clock, which permits the immediate first advance/presentation but causes the existing checked schedule deadline to overflow. Pass nil audioOutput in this private test mode, as other retry modes already do, so the deterministic scheduler fault needs no AVFAudio service. The second session uses the ordinary clock. Do not modify LFHost.h, LFHostSession.m, a public API, or add a global fault switch.

    Add this third journey to run-native-open-retry.sh, with a fresh result path, exact playback-specific result line, bounded waits and its existing attributable process cleanup. Record actual scheduler error code, cleanup/destroy ordering, alert text classification, disabled Open during the alert, enabled native Open after dismissal, successful retry/current presentation and no stale state changes. Keep test counters specific to each mode so the existing reader/load/allocation counts remain authoritative. Print the aggregate marker only after the third journey has exited too. Update documentation with the distinction and recovery.

    Run the final relevant native trio after all source/review fixes using the already configured installed-host build. native_window_smoke checks the existing production pixel/presentation/audio path; native_open_retry covers the new state/action/geometry/error behavior; native_lifecycle covers responsive close and owner drainage. Build the native supervisor and its protocol dependency before this run. Execute CTest sequentially through the narrow outside-sandbox path described in context, retaining the existing native_window_smoke/native_lifecycle bounds and the 60-second native_open_retry bound with the reduced internal waits above; capture fresh log/JUnit. Wait for every harness and its attributable app/window to exit before another native launch or return. Investigate failures before any bounded focused retest; preserve actual failed/unrun evidence. The SDK, public API, core behavior and relocation machinery are unchanged, so the full canonical route adds no necessary distinct evidence to this slice.

    Complete scoped code review and fixes, then retain only task-owned evidence with source/fixture/imported-archive identity and actual command statuses. Summarize structured coverage per WORKFLOW.md, including the limit that accessibility notification submission is verified but spoken output and subjective UI preference are not measured. Let the Quick orchestrator own STATE/quick registry and final bookkeeping; leave Phase 9's receipt stop intact.
  </action>
  <verify>
    <automated>cmake --build build/quick-261104-mjg-host --target installed_macos_host native_smoke_supervisor native_smoke_protocol_controls --parallel 2
ctest --test-dir build/quick-261104-mjg-host -R '^(native_window_smoke|native_open_retry|native_lifecycle)$' --parallel 1 --output-on-failure --no-tests=error --output-log "$PWD/.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.log" --output-junit "$PWD/.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/final-native.junit.xml"</automated>
    Reconfigure the same installed-host build before this final build if CMake registration changed after Task 1. The CTest command runs outside the workspace sandbox using the supported tool permission path. The trio intentionally exceeds a 60-second aggregate while retaining the current 120/60/90-second per-test limits. Require all three named tests present, passed and not skipped, the final UI aggregate and existing production pixel/audio/lifecycle markers, and no attributable host process after completion.
  </verify>
  <done>The real deterministic scheduler refusal produces playback-specific cleanup-first feedback and successful native retry. All three focused native checks pass after the final relevant change/review, evidence is fresh and attributable, and remaining limits are explicit without changing Phase 9 or upstream authority.</done>
</task>
</tasks>

<threat_model>
Configured blocking threshold is high. This is native AppKit host work; ASVS web controls are not claimed as native qualification.

| Boundary | Description |
|----------|-------------|
| Asynchronous session to AppKit state | Old callbacks can arrive after replacement or close; identity/generation guards must prevent incorrect status or alerts. |
| Native command to modal/session lifecycle | Button and menu must share eligibility so repeated keyboard input cannot create overlapping panels/work. |
| Caller filename to user-visible feedback | Display only a basename, never a full user path; keep full paths out of alerts and tracked evidence. |
| Native smoke to local processes | Bounded checks own only their attributed test instances and must prove exit. |

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-quick-261104-mjg-01 | Tampering | Stale content/presentation/start completions | medium | mitigate | Shared guarded status path, captured session/generation identity, obsolete-callback negative controls and no post-close update. |
| T-quick-261104-mjg-02 | Denial of service | Open command/modal state | medium | mitigate | One predicate, AppKit menu validation, defensive action guard and actual Cmd+O dispatch assertions. |
| T-quick-261104-mjg-03 | Information disclosure | Status/alert/evidence text | low | mitigate | Basename-only status, generic error copy and sanitized retained command/process records. |
| T-quick-261104-mjg-04 | Denial of service | Native test process lifecycle | medium | mitigate | Existing bounded launch/result/exit waits, attributable cleanup only, final marker after all children exit. |
| T-quick-261104-mjg-SC | Tampering | Dependency supply chain | low | accept | No new dependency or package-manager install; use the repository's existing verified public pins and framework links. |
</threat_model>

<verification>
The acceptance boundary is the changed native application built against fresh installed SDK artifacts in this worktree. The focused retry journey covers state/accessibility submissions, native command validation, attached-window minimum geometry, actual checked scheduler refusal, cleanup and retry. Final production-window and lifecycle tests preserve existing pixel/audio/close behavior. Preserve precise source/fixture/archive identity and actual log/JUnit statuses. Do not substitute prior archived success or a direct helper-only test for the current attached app journey. No user-run UAT is required for these agent-verifiable checks.
</verification>

<success_criteria>
- All accepted content feedback, native Open, minimum-window and accurate-error behaviors have fresh passing focused evidence through the installed native app.
- Existing controller help, presentation/audio/core semantics, public API and dependency surface remain consistent; the whole task touches only its four declared source/doc files and task-owned planning/evidence.
- Every launched test app/window exits and no unrelated instance is terminated.
- Phase 9 and the upstream release/CI stop remain parked; no canonical run, hosted run, sibling edit, hardware claim or new milestone occurs.
</success_criteria>

## Source coverage audit

| Source | Item | Coverage |
|--------|------|----------|
| GOAL | Approved independent host feedback/action/layout/error polish | Tasks 1–3 |
| REQ | HOST-02 caller content path and controlled refusal/retry | Tasks 1, 3; supporting archived requirement |
| REQ | HOST-03 attached production presentation and geometry | Tasks 1, 2; final production-window check |
| REQ | HOST-06 responsive host scheduling/start failure | Tasks 1, 3; real checked scheduler refusal |
| REQ | HOST-07 cleanup and close/error lifecycle | Tasks 1, 3; final lifecycle check |
| CONTEXT D-01 | Visible/accessibility empty/opening/first-current-presentation ready; unchanged controller legend; obsolete-callback safety | Task 1, preserved by Tasks 2–3 |
| CONTEXT D-02 | One Open predicate; native menu/key behavior; retry | Tasks 1, 3 |
| CONTEXT D-03 | Derived content minimum and actual smallest-size verification; existing layout | Task 2 |
| CONTEXT D-04 | Playback/scheduler error distinction and recovery | Task 3 |
| CONTEXT D-05 | Existing AppKit/harness; no audio controls/dependency; bounded focused independent work | Every task and verification |
| RESEARCH | Window-title status plus transition-only announcements | Task 1 |
| RESEARCH | AppKit validation disables unavailable keyboard equivalents | Task 1 |
| RESEARCH | contentMinSize measured in content coordinates | Task 2 |
| RESEARCH | Distinct existing Advance/Scheduler errors; cleanup-first recovery | Task 3 |
| RESEARCH | Native smoke/open retry/lifecycle are focused validation seams | Tasks 1–3 |

No current roadmap requirement is imported from Phase 9. Mute/volume, broad redesign, new dependency, public API, upstream release work and canonical/hosted qualification are excluded by the accepted task boundary, not omitted deliverables.

<output>
Create `.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/261104-mjg-SUMMARY.md` with actual outcomes, structured coverage, focused evidence and limits. The orchestrator performs Quick state bookkeeping after execution/review/verification.
</output>
