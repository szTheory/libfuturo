---
phase: quick-261109-ela
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md
autonomous: true
requirements: [HOST-05]
estimate:
  tokens: 11000
  raw_tokens: 22000
  tasks: 2
  confidence: med
must_haves:
  truths:
    - A supported startup completes and publishes its original frame and PCM before a deliberately malformed result is injected on the first steady timer advance.
    - The malformed steady result reaches the real advanceOne guard and produces no additional PCM scheduling, observer PCM/frame copy, frame invalidation, or frame callback.
    - The timer failure independently disarms audio, stops output, destroys the instance, and releases buffers in order; output stop, destruction, and release each occur exactly once, including after a later timer delivery and explicit stop.
    - The AJD record distinguishes fresh focused host evidence from historical canonical qualification and closes only behavior demonstrated by executable assertions.
  artifacts:
    - path: tests/installed-macos-host/LFHostTests.m
      provides: Deterministic malformed steady-result case with a successful-startup baseline and ordered cleanup oracle.
    - path: tests/installed-macos-host/LFHostSessionTesting.h
      provides: Private tracer-only post-open mutation arming and existing timer test declarations.
    - path: .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md
      provides: Reconciled AJD truth table and current focused evidence references.
  key_links:
    - from: tests/installed-macos-host/LFHostTests.m
      to: tests/installed-macos-host/LFHostSession.m
      via: Armed one-shot mutation of real lf_advance metadata followed by manual delivery at the first steady deadline.
    - from: tests/installed-macos-host/LFHostSession.m
      to: tests/installed-macos-host/LFHostTests.m
      via: Existing observer events and counting audio output expose refusal, ordered cleanup, and publication deltas.
---

<objective>
Close the remaining AJD host audio metadata evidence gap by injecting one unsupported audio tuple on a deterministic steady timer advance and proving rejection plus independent exactly-once cleanup. Refresh the existing AJD verification and summary without starting a machine-state milestone or changing the NES external gate.

Purpose: Startup injection is already implemented; the old AJD record does not reflect it, and timer-driven refusal still needs executable coverage.
Output: One focused host regression and truthful AJD evidence reconciliation.
</objective>

<context>
@AGENTS.md
@.planning/WORKFLOW.md
@.planning/skills/libfuturo-workflow/SKILL.md
@.planning/PROJECT.md
@.planning/workstreams/machine-state/STATE.md
@.planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/261104-dyr-SUMMARY.md
@.planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md
@.planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md
@tests/installed-macos-host/LFHostSessionTesting.h
@tests/installed-macos-host/LFHostSession.m
@tests/installed-macos-host/LFHostTests.m
@tests/installed-macos-host/LFHostTimingTests.m
@tests/installed-macos-host/CMakeLists.txt
</context>

<discovery>
Level 0: Existing real installed Muhtari API 7 tracer, counting audio output, serialized callback queue, private one-shot result mutation, manual timer delivery, and controlled-clock patterns establish the architecture. No dependency, external service, or public API integration is added; API capability coverage is inapplicable. No singular/plural, optionality, or derived/chosen architecture transition occurs; no assumption-delta detector is needed. No schema files change. HOST-05 is the archived requirement associated with AJD, not a new machine-state requirement.

The current mutation is consumed by the first successful advance. Add a guarded post-open arming method instead of altering production scheduling or making test callbacks persistent. Existing advanceOne validation precedes scheduleSamples, frame construction and observer copies. handleTimer calls stopWithCompletion:nil after failure and has no NSError callback. Disarm may be repeated by explicit stop; do not assert exactly one disarm. The terminal output stop, instance destruction and buffer release must each remain exactly once.

Grounded local inputs exist: build/quick-261104-dyr-prefix contains the API 7 installed package; build/debug-host-diagnostic.a78 and tests/installed-consumer/muhtari_oracle.h exist. Configure a new focused host build directly from current checkout source against these retained installed libraries. Record their identities and qualify only the changed host boundary, not a rebuilt SDK or relocated canonical route. No separate host_timing run is needed because scheduler code and deadline arithmetic are unchanged; the new tracer case directly exercises the timer refusal path.
</discovery>

<tasks>

<task type="tracer" tdd="true">
  <name>Prove malformed steady-result refusal and independent cleanup</name>
  <files>tests/installed-macos-host/LFHostSessionTesting.h, tests/installed-macos-host/LFHostSession.m, tests/installed-macos-host/LFHostTests.m</files>
  <behavior>
    - A valid startup produces exactly one scheduled PCM batch and one published frame before any result mutation.
    - The first due manually delivered steady advance mutates a real supported positive-sample result to an unsupported encoding, records balanced advance notifications, and returns nil frame and nil PCM to the observer.
    - Scheduling, frame/audio observer publication, invalidation, and callback counts do not increase after the startup baseline; automatic failure cleanup completes before the test requests an explicit stop.
    - A later manual timer delivery performs no new core work or publication; explicit stop completes without repeating output stop, destruction, or release.
  </behavior>
  <action>
    Add one focused steady-result scenario to LFHostTests.m, reusing LFMetadataTrace, LFCountingAudioOutput, existing event names and generated real-core fixture. First establish that its new steady-specific assertions reject a narrow deliberate fault, such as temporarily ignoring the result audio predicate in the local test build; restore that fault before the final build. Preserve existing startup/profile/zero-sample/control/lifetime cases and the stable final host_tracer marker.

    In LFHostSessionTesting.h declare the already implemented enableManualTimerDeliveryForTesting, deliverTimerForTestingWithCompletion:, and readTimingStateForTesting: methods. Add a private BOOL armResultMutationForTesting: method accepting a non-null LFHostSessionResultMutation. Implement it only within LF_HOST_SESSION_TESTING in LFHostSession.m: under the existing synchronization, require a successful open, manual timer mode, no timer started yet, no stop, and no pending result mutation; copy the callback and return YES, otherwise return NO without changing state. Keep configureTestingBeforeOpen behavior unchanged. The existing successful-advance consumption clears the callback once; existing stop clears pending callbacks. Do not change LFHost.h, the result guard, timer scheduling, output ownership, CMake target definitions, or any public SDK files.

    Construct the new session with a fixed synchronized fakeNow, serial callback queue, observer, counting audio output and allocation counter. Enable manual delivery before open. Open with no result mutation; await successful completion and drain the callback queue to establish exactly one startup advance, one positive schedule, one frame callback and one frame/audio observer publication. Retain the startup frame bytes to prove they remain immutable. Arm the new mutation only after this baseline, then start steady updates and await successful start. Read scheduler state, require active/index 1/nonzero future deadline, set fakeNow exactly to the returned deadline, and manually deliver one timer event. Use bounded semaphore waits and owner/callback queue barriers rather than wall-clock scheduling sleeps.

    The mutation must assert every original result field checked by advanceOne, with the steady sample oracle LF_MUHTARI_ORACLE_STEADY_FRAME_SAMPLES rather than the startup-only helper's first-frame literal; assert supported profile, positive PCM and capacity before changing only audio_encoding to the already tested unsupported value. Record a named mutation event. Verify exactly one mutation and exactly two real core advances overall, including supported startup. The second advance-finished observer notification must contain nil frame and nil audio. Require unchanged startup schedule count, frame/audio publication count, invalidation count and callback count. The absence of observer copies is observed dynamically; retain source-order review for allocation/copy ordering rather than inventing an internal-copy counter.

    Because stopWithCompletion enqueues owner cleanup after handleTimer, timer-delivery completion alone is insufficient. After that completion, enqueue readTimingStateForTesting and await it; its owner-queue position follows automatic teardown. Before issuing any explicit stop, assert inactive timer, deadline cleared, one output stop, one instance destruction and one buffer release, with mutation then rejected advance-finished then audio disarm then stop then destroy then release. Require the original frame bytes unchanged. Deliver a later timer event and await completion, then explicitly stop and await completion; compare terminal counts and all publication/core-work counts to the post-failure snapshot. Allow repeated disarm, which is existing idempotent stop behavior. Do not expect an asynchronous NSError from the steady failure. Emit a distinct steady-result pass marker with useful counts only after all assertions pass. Preserve bounded cleanup on test failures and diagnostics identifying the event trace.

    Configure the focused build with cmake -S tests/installed-macos-host -B build/quick-261109-ela-host -DCMAKE_BUILD_TYPE=Debug -DEXPECTED_INSTALL_PREFIX="$PWD/build/quick-261104-dyr-prefix" -DMUHTARI_FIXTURE_PATH="$PWD/build/debug-host-diagnostic.a78" -DMUHTARI_ORACLE_INCLUDE_DIR="$PWD/tests/installed-consumer". These paths resolve from the current checkout. Retain focused configure/build output, test log/JUnit and source/fixture/imported archive identities under this Quick directory. Native audio constructors may require the established system-component access outside the restricted workspace sandbox; inspect that known environment boundary if construction aborts. Do not weaken the test or rerun the full canonical route for this task.
  </action>
  <verify>
    <automated>cmake --build build/quick-261109-ela-host --target host_tracer && ctest --test-dir build/quick-261109-ela-host -R '^host_tracer$' --output-on-failure --no-tests=error --verbose --output-junit "$PWD/.planning/workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/focused-tracer.junit.xml" --output-log "$PWD/.planning/workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/focused-tracer.log"</automated>
    <fails_when>Non-zero exit, CTest reports no tests executed, or the passing host_tracer output lacks the steady-result pass marker.</fails_when>
  </verify>
  <done>The current-source host_tracer passes its existing cases and the named steady-result case, proving a successful startup, actual timer-driven mutation, publication refusal, automatic teardown before explicit stop, and exactly-once terminal cleanup after post-stop timer delivery and explicit stop. The deliberate fault is restored and no production behavior changes.</done>
</task>

<task type="auto">
  <name>Reconcile AJD with fresh focused evidence and preserve historical scope</name>
  <files>.planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md, .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md</files>
  <action>
    Refresh the existing AJD report and summary using the final passing focused log/JUnit and current assertions. Correct the stale claims that only predicate tests exist: startup profile, positive/zero-result, control and lifetime cases already exist from DYR and run in the current focused tracer; the new scenario adds timer-driven refusal and cleanup. Keep the historical Nov 4 canonical successes/failure and their exact-source scope clearly dated; this Quick does not create new canonical, system-audio, relocated-package, hosted, other-profile or physical-audibility evidence. Preserve original task commits and record follow-up implementation identities separately.

    Update AJD status, truth table, behavior_unverified counts/items, re-verification details, coverage and remaining-limit prose consistently, closing only assertions the retained current run proves. State that steady failure is observed by rejection and cleanup, without an NSError callback. Use supported verifier fingerprint tooling when refreshing covered_files/covered_digest; do not hand-author a digest or claim fresh canonical qualification. The Quick orchestrator/verifier owns final generated verification metadata if its supported route must run after the summary is saved. Add structured coverage with real refs, passing statuses and human_judgment:false. Write this Quick's own execution summary through the normal output step with source identity, commands, results, final review and residual scope. Keep root/workstream milestones, v1.8 records, PRODUCT-ROADMAP and the NES gate outside this change; broader planning reconciliation is separate.
  </action>
  <verify>
    <automated>git diff --check HEAD</automated>
    <fails_when>Non-zero exit indicating whitespace errors or conflict markers in the refreshed AJD records.</fails_when>
  </verify>
  <done>AJD's report and summary consistently cite the passing focused startup and steady-refusal coverage, retain historical canonical provenance and scope, and contain no invented current-source qualification. This Quick's summary records the exact checks and remaining limits.</done>
</task>

</tasks>

<source_audit>
| Source | Item | Coverage |
|---|---|---|
| GOAL | Quick description: steady invalid tuple, no post-error publication, exactly-once cleanup, AJD refresh | Task 1 and Task 2 |
| REQ | Archived HOST-05 audio metadata behavior | Task 1 and Task 2; no new milestone assignment |
| RESEARCH | Current source: one-shot startup mutation, existing manual timer hooks, deferred owner cleanup, no steady NSError callback | Task 1 |
| CONTEXT | Focused Quick only, controlled clock, retained canonical history, no milestone or NES-gate changes | Both tasks; no CONTEXT.md or D-NN decisions supplied for this Quick |
</source_audit>

<verification>
Run the focused configure, build and host_tracer command after the final source change, inspect the new steady-result marker and existing metadata markers, retain current source/library/fixture identities, and review the three source changes for test-macro confinement and queue ordering. No full canonical rerun or separate timer regression is required because existing scheduler behavior is unchanged and the new case executes the exact failure path. Run git diff --check after evidence/document updates. This task adds no security-sensitive product behavior or new trust boundary; no security register or package install is needed.
</verification>

<success_criteria>
One deterministic steady timer result is malformed only after a successful supported startup, rejected before observable PCM/frame use, and triggers ordered terminal cleanup exactly once independently of explicit stop. Post-stop work cannot restart the session. Existing tracer checks pass. AJD cites the new proof without broadening qualification or changing any milestone/external gate.
</success_criteria>

<output>
Create .planning/workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/261109-ela-SUMMARY.md with actual commands/results, structured coverage and retained focused evidence references when done.
</output>
