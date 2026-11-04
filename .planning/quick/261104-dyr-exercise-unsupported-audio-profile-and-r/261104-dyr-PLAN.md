---
phase: quick-261104-dyr
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/CMakeLists.txt
autonomous: true
requirements: [HOST-05]
estimate:
  tokens: 11000
  raw_tokens: 22000
  tasks: 1
  confidence: med
must_haves:
  truths:
    - A session rejects an unsupported real-core profile before content reading, core creation/loading/advancement, output allocation, scheduling or publication.
    - A session rejects unsupported real-core result metadata with produced samples and with zero samples before scheduling PCM or publishing frame/audio snapshots.
    - Failures report the correct session error only after audio disarm/stop, applicable one-time instance destruction, and output-buffer release notification in order.
    - Metadata mutation and reader injection are per-session and compiled into host_tracer only; LFHost.h, the public SDK, production host behavior and dependencies remain unchanged.
    - Fresh focused installed-core tracer evidence and one final outside-sandbox canonical execution establish only the selected local profile; Phase 9 remains stopped.
  artifacts:
    - path: tests/installed-macos-host/LFHostSessionTesting.h
      provides: Compile-guarded private category for pre-open, instance-scoped test configuration
    - path: tests/installed-macos-host/LFHostSession.m
      provides: Test-only mutations immediately after real profile/advance calls and before existing guards
    - path: tests/installed-macos-host/LFHostTests.m
      provides: Installed-core session failures, spy control, bounded waits and ordered-cleanup assertions
    - path: tests/installed-macos-host/CMakeLists.txt
      provides: Testing macro on host_tracer only, retaining existing required test registration
  key_links:
    - from: tests/installed-macos-host/LFHostTests.m
      to: tests/installed-macos-host/LFHostSession.m
      via: Private per-session callbacks mutate records returned by the installed real lf_get_profile and lf_advance calls
    - from: tests/installed-macos-host/LFHostSession.m
      to: tests/installed-macos-host/LFHostAudioMetadata.h
      via: Existing validation rejects injected records before scheduleSamples, NSData PCM copies and publishFrame
    - from: tests/installed-macos-host/CMakeLists.txt
      to: tests/installed-macos-host/LFHostSessionTesting.h
      via: LF_HOST_SESSION_TESTING is a PRIVATE compile definition of host_tracer alone
    - from: scripts/check.sh
      to: tests/installed-macos-host/LFHostTests.m
      via: Existing relocated installed_macos_host route rebuilds and runs the strengthened host_tracer
---

<objective>
Exercise unsupported audio profile and result metadata through LFHostSession using the real installed Muhtari core, and prove rejection before host PCM use plus ordered cleanup through a private test seam.

Purpose: close the session-level failure-injection gap left by the HOST-05 predicates without changing the supported tuple or public API.
Output: one focused tracer change across four host-test files and fresh task-local verification evidence. This independent Quick follow-up does not plan or resume Phase 9.
</objective>

<execution_context>
@$HOME/.codex/gsd-core/workflows/execute-plan.md
@$HOME/.codex/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.planning/WORKFLOW.md
@.planning/skills/libfuturo-workflow/SKILL.md
@.planning/PROJECT.md
@.planning/STATE.md
@.planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/261104-dyr-RESEARCH.md
@.planning/debug/resolved/avfaudio-host-timing.md
@tests/installed-macos-host/LFHost.h
@tests/installed-macos-host/LFHostAudioMetadata.h
@tests/installed-macos-host/LFContentReader.h
@tests/installed-macos-host/LFAudioOutput.h
@tests/installed-macos-host/LFHostSession.m
@tests/installed-macos-host/LFHostTests.m
@tests/installed-macos-host/CMakeLists.txt

Discovery level 0: the completed task research identifies existing predicates, installed-core session, dependency injection and CMake/CTest patterns. No new library or external API integration is needed. Existing build/debug-host/CMakeCache.txt resolves the installed package under build/debug-host-prefix, the generated fixture at build/debug-host-diagnostic.a78 and the oracle under tests/installed-consumer. Use a dedicated task build below to avoid changing the earlier debug configuration. Existing build/check contains the already-built pinned core artifacts used to stage the focused consumer.

## Artifacts this phase produces
- build/quick-261104-dyr-prefix/

This dedicated installed package is produced by the existing focused install step; it is ignored build output, not a tracked source change. The install command resolves its prefix from the checkout root; EXPECTED_INSTALL_PREFIX resolves ../../build/quick-261104-dyr-prefix from tests/installed-macos-host, yielding the same directory.

No external API integration: this task adds internal regression instrumentation around existing lf_* calls and an injected host-private audio wrapper; it adds no SDK capability, external service or supported profile. If the coverage detector fires on these terms, record that reasoned declaration in task-local COVERAGE.md rather than inventing a capability matrix. Assumption-delta scan of quick-261104-dyr returned skipped/phase_unresolved; this is not a negative scan. Scope inspection finds no singular/plural, optionality or derived/chosen transition, so record no-change without claiming a model migration. The scope contains no database schema or schema-push action. Security configuration: security_asvs_level=1; security_block_on=high.

Preserve unrelated untracked .DS_Store, .planning/research/.cache/, docs/coordination/, macos-host-evidence-controls/ and any other unrelated work. No public header, SDK, profile policy, timeout, hosted CI, sibling repository, hardware, release or Phase 9 gate change is authorized. Only one final canonical run is allowed; bounded focused tracer feedback and static inspection are separate from that allowance.
</context>

<tasks>
<task type="tracer" tdd="true">
  <name>Prove installed-core metadata refusal and cleanup through LFHostSession</name>
  <files>tests/installed-macos-host/LFHostSessionTesting.h, tests/installed-macos-host/LFHostSession.m, tests/installed-macos-host/LFHostTests.m, tests/installed-macos-host/CMakeLists.txt</files>
  <precondition>build/check has its current pinned installable libfuturo/Muhtari artifacts, and build/debug-host-diagnostic.a78 is the project-generated fixture with SHA-256 783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256; assert these before the focused configure and report any unmet prerequisite.</precondition>
  <behavior>
    - Profile case: the real successful profile is observed as supported, then audio_channels becomes 2. Open fails once with LFHostSessionErrorDomain/LFHostSessionErrorProfile. Reader calls, allocator calls, create/load/advance/allocation/publication events, frame callbacks and schedule calls are all zero; no destruction occurs.
    - Positive-sample result case: the real supported profile loads the generated fixture, creates one real instance and allocates both outputs. The first real successful advance has the expected positive first-frame sample count before audio_encoding becomes an unsupported value. Open fails once with LFHostSessionErrorAdvance, and AdvanceFinished has nil frame and nil audio. No PCM scheduling, frame invalidation or frame callback occurs.
    - Zero-sample result case: observe the same real successful positive-sample advance, then set audio_produced_samples to zero and corrupt the same encoding field. The error and no-publication assertions remain identical, demonstrating metadata validation independent of sample count.
    - Failure ordering: synchronized event records prove disarm precedes stop; stop precedes destruction when an instance exists; destruction precedes buffer-release notification; buffer-release precedes failed-open completion. Profile rejection still emits release without any allocation. Result cases each destroy once and release once. A subsequent explicit stop completes without another stop/destroy/release or PCM use.
    - Spy control: a separate unmutated real-core session using the same fake audio output records a positive scheduling call and succeeds, then stops cleanly. Faulted sessions cannot contaminate this session. Existing pure predicate matrix and first/steady real-core PCM oracle checks continue passing.
  </behavior>
  <action>
    Establish the new behavioral assertions before wiring mutation dispatch, and record a failing targeted run caused by missing injection behavior; a compilation error is not behavioral red evidence. Then implement the private hook and rerun the targeted check. The production validation already exists: do not replace or weaken it to support the tests.

    Add LFHostSessionTesting.h with a guarded private LFHostSession category, importing the existing host and C types. Define profile/result mutation block types and a pre-open configuration selector that accepts optional mutation blocks and an optional LFContentReader spy. Compile declarations, new state, configuration method and invocation sites only when LF_HOST_SESSION_TESTING is defined. Add target_compile_definitions(host_tracer PRIVATE LF_HOST_SESSION_TESTING=1) only to host_tracer. Do not modify LFHost.h or any installed header. Configuration must be rejected after opening/opened/stopping; copy callbacks per instance, consume them once on the owner queue, and clear remaining callbacks on shutdown to avoid retained-session cycles. Make configuration and opening synchronization consistent so tests cannot race mutable callback state.

    Invoke the profile mutation after a successful real lf_get_profile and before profileIsSupported. Invoke the result mutation after a successful real lf_advance and before the existing result guard or any schedule/copy/publication; preserve core-call reservation release and all original error/cleanup behavior. No global swizzling, process environment fault switch, mock/replacement core, linker wrapping or public switch is needed. The injected callback must assert the original record/status expectation before mutating the selected field, so these tests cannot pass without actually traversing the real installed core.

    In LFHostTests.m add a counting LFContentReader subclass and an LFAudioOutput subclass initialized through the inherited NSObject initializer, avoiding the AVFAudio-constructing initializer. Override scheduleSamples:count:, disarm and stop with deterministic counters/event recording; scheduling returns success for the unmutated control. Use the existing outputAllocator injection with a counting calloc-compatible allocator so real teardown can free it normally. Inject the reader only through the guarded private configuration. A synchronized event log shared by the observer, fake audio and completion establishes ordering across the owner/callback queues; record access must itself be race-free.

    Add helpers that run the profile, positive-sample result, zero-sample result and unmutated control sessions independently against the supplied fixture path. Assert every behavior above, including exact mutation invocation counts, real pre-mutation supported tuple and positive produced count, zero content-reader calls on profile refusal, applicable lifecycle counts, nil observer outputs and no scheduled/published PCM. Use serial callbacks and bounded semaphore waits, and wait for owner/callback drainage before inspecting or releasing each session. Failure diagnostics identify case, error, counters and event sequence. Do not start steady timers for the failure sessions. Keep the whole tracer within its existing 15-second CTest timeout; prefer one shared bounded deadline for these short cases instead of additive long waits. Preserve the established success marker and print it only after all old and new assertions pass; a separate concise metadata-session marker may describe the new assertions.

    Stage a dedicated installed package from existing build/check artifacts and configure the current host source with the exact repo-root commands in verify. This is an actual installed consumer linked through imported targets, not a source core or preserved old executable. Record source diff/identity, fixture digest and resolved imported archives with focused evidence. Build the normal installed_macos_host target too and inspect its target compilation records plus nm output: the new configuration selector must exist in host_tracer and be absent from installed_macos_host; only host_tracer compilation records define LF_HOST_SESSION_TESTING. Inspect LFHost.h diff to confirm it is unchanged. These are new assertions, so no bare negative count gate is prescribed; compare target-specific records and exact selector symbols rather than comments or unrelated targets.

    Complete in-scope review and fixes before the final canonical run. After the final code change invoke ./scripts/check.sh exactly once using exec_command with sandbox_permissions=require_escalated, shell=/bin/bash, login=false and this checkout as workdir. The existing AVFAudio sandbox differential requires that outside-sandbox path. Capture stdout/stderr in this task's canonical-check.log and the actual status in canonical-check.exit; poll the same process to completion rather than rerunning. Preserve existing script stage bounds. If escalation is rejected, record the denial and leave that route unrun; do not substitute a sandbox run. If the canonical run fails or further code changes become necessary afterward, diagnose and retain the failure/gap without another canonical run under this allowance.

    Retain focused JUnit/log plus the canonical root required-results.tsv, verification-identity.txt and the nested installed-host report/log/JUnit actually referenced by that execution under the task directory; bind evidence to this run rather than stale files. Inspect the new tracer assertions, all required canonical results and native process/window cleanup. Wait for any launched native test window and its harness to exit; clean up only attributable descendants. Do not treat a focused tracer pass as a canonical pass or as hardware audibility. Summarize coverage, evidence and remaining limits in this task's SUMMARY/VERIFICATION with structured coverage per WORKFLOW.md. Let the Quick orchestrator own STATE/quick-registry bookkeeping; preserve Phase 9's gate and unrelated signal-cancellation gap. Commit only the four source files and explicitly task-owned evidence/records after current checks and scoped review.
  </action>
  <verify>
    <automated>cmake --install build/check --prefix build/quick-261104-dyr-prefix
cmake -S tests/installed-macos-host -B build/quick-261104-dyr-host -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DEXPECTED_INSTALL_PREFIX=../../build/quick-261104-dyr-prefix -DMUHTARI_FIXTURE_PATH="$PWD/build/debug-host-diagnostic.a78" -DMUHTARI_ORACLE_INCLUDE_DIR="$PWD/tests/installed-consumer"
cmake --build build/quick-261104-dyr-host --target host_tracer installed_macos_host
ctest --test-dir build/quick-261104-dyr-host -R '^host_tracer$' --output-on-failure --no-tests=error --output-log "$PWD/.planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/focused-tracer.log" --output-junit "$PWD/.planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/focused-tracer.junit.xml"</automated>
    Run each command sequentially and stop on nonzero; these are focused setup/build/test steps, not a shell list that may hide an earlier failure. Reuse the configured build for subsequent focused feedback. The filtered CTest has the existing 15-second timeout. After final code/review changes, run the sole canonical command outside the sandbox, decoded as shell redirections: ./scripts/check.sh &gt; .planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/canonical-check.log 2&gt;&amp;1; capture its real exit status to canonical-check.exit and return that status. This canonical run intentionally exceeds a short task check. The post-execution verifier consumes retained runtime evidence without invoking another canonical run.
  </verify>
  <done>
    All three malformed-metadata session cases plus the unmutated spy control pass through real installed Muhtari calls. Assertions establish no early content/allocation on profile refusal, no PCM schedule/copy/publication on result refusal, correct errors and ordered one-time cleanup. Existing tracer oracle assertions remain valid. Build/symbol inspection proves the new seam exists only in host_tracer, and LFHost.h and public artifacts are unchanged. The single final outside-sandbox canonical route has complete passing fresh evidence and attributable cleanup, or any failure/denial remains an explicit completion gap without retry. No supported tuple, dependency, external stop or unrelated work changes.
  </done>
</task>
</tasks>

<threat_model>
ASVS level 1; high-severity findings block completion. This private compile-time test seam is not a new runtime/public attack surface.

| Boundary | Risk and mitigation |
|----------|---------------------|
| Installed core metadata to host PCM use | Mutate real returned metadata before existing guards; test no schedule, copy or publication for positive and zero-sample refusal. |
| Test instrumentation to production host | Target-private macro gates declarations/state/implementation; inspect actual compile records and selector symbols in test and app binaries. |
| Native verification to local OS/evidence | One authorized outside-sandbox canonical run, existing bounds, attributable cleanup and fresh run-bound evidence. |

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-quick-261104-dyr-01 | Tampering | Private metadata callbacks | medium | mitigate | Per-instance pre-open one-shot configuration; preserve real calls/guards; clear callbacks at consumption/shutdown; prove production absence. |
| T-quick-261104-dyr-02 | Denial of service | Asynchronous failure teardown | medium | mitigate | Bounded waits and serialized event assertions; fake audio avoids OS audio initialization for injected cases; inspect canonical child/window cleanup. |
| T-quick-261104-dyr-03 | Repudiation | Verification evidence | medium | mitigate | Record exact source/fixture/archive identity, actual exit statuses and run-referenced reports; retain failures and unrun stages accurately. |
| T-quick-261104-dyr-SC | Tampering | Dependency installation | high | mitigate | Add no packages; use existing pinned installed artifacts and canonical dependency route only. |
</threat_model>

<source_audit>
| Source | Item | Coverage |
|--------|------|----------|
| GOAL | Assigned Quick goal: session metadata refusal before PCM use and cleanup | Single tracer covers profile, positive-sample result, zero-sample result and ordered completion; no roadmap phase goal changes. |
| REQ | HOST-05 regression follow-up | Real installed core through LFHostSession, errors and no PCM use/publication; existing accepted tuple/oracles retained. |
| RESEARCH | Target-only per-session mutations after real profile/advance calls | Guarded category/state, host_tracer-only definition, actual compile/symbol inspection. |
| RESEARCH | Fake audio, lifecycle observation and no pre-profile content/allocation | Audio spy control, private counting reader, existing allocator and synchronized ordered observer records. |
| RESEARCH | Positive/zero-sample rejection, release event without allocation, scoped verification | Explicit behavior cases distinguish both sample branches and profile no-allocation; focused CTest plus sole final outside-sandbox canonical route. |
| CONTEXT | Private seam, no public API/dependency/gate changes, preserve unrelated work | Task ownership and explicit authority limits; no numbered CONTEXT decisions or deferred ideas apply. |
</source_audit>

<verification>
Focused host_tracer proves the new session error branches against a real installed core; target build/compile/symbol inspection proves seam confinement. One final ./scripts/check.sh outside the workspace sandbox proves the broader current-source local route, including rebuilt relocated host and native cleanup, only if its fresh required reports pass. Missing, failed, skipped or denied checks remain gaps. The verifier uses recorded evidence and read-only inspection; it cannot spend a second canonical run.
</verification>

<success_criteria>
The session-level metadata failure gap is closed for the selected installed Muhtari/macOS profile with explicit no-PCM-use and ordered-cleanup evidence, the seam is absent from the app/public contract, and the one final canonical route passes. Phase 9 remains parked on its existing external receipt gate; unrelated cancellation/hardware/platform claims remain unchanged.
</success_criteria>

<output>
Create .planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/261104-dyr-SUMMARY.md and 261104-dyr-VERIFICATION.md, plus task-local focused/canonical evidence. Report actual checks, remaining limitations and next actor; context may clear only after code/evidence/continuity are committed or explicitly preserved.
</output>
