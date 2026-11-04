---
phase: quick-261104-ajd
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - tests/installed-macos-host/LFHostAudioMetadata.h
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
autonomous: true
requirements:
  - HOST-05
estimate:
  tokens: 9000
  raw_tokens: 18000
  tasks: 1
  confidence: med
must_haves:
  truths:
    - The macOS host accepts audio only when the profile declares S16-native encoding, interleaved layout, exactly 48000/1 Hz and one channel.
    - Every successful advance must declare the same accepted audio tuple before the host schedules samples, copies PCM for observers, or publishes the frame.
    - Unsupported profile or result metadata follows the existing session error and cleanup path, without resampling, reinterpretation, or silently dropping the malformed result.
    - Deterministic regressions reject each unsupported metadata field independently, including rate numerator, denominator and channel-count boundaries, while the pinned real-core session and audio output remain valid.
  artifacts:
    - path: tests/installed-macos-host/LFHostAudioMetadata.h
      provides: Private pure predicates for the accepted profile and result audio tuples
    - path: tests/installed-macos-host/LFHostSession.m
      provides: Profile and advance guards preceding all host interpretation of PCM
    - path: tests/installed-macos-host/LFHostTests.m
      provides: Deterministic metadata matrix and existing installed real-core tracer
  key_links:
    - from: tests/installed-macos-host/LFHostSession.m
      to: tests/installed-macos-host/LFHostAudioMetadata.h
      via: profileIsSupported and advanceOne call the shared predicates
    - from: tests/installed-macos-host/LFHostTests.m
      to: tests/installed-macos-host/LFHostAudioMetadata.h
      via: Tests exercise the exact predicates used before PCM consumption
    - from: scripts/check.sh
      to: tests/installed-macos-host/LFHostTests.m
      via: installed_macos_host relocated-consumer route builds and runs host_tracer
---

<objective>
Reject unsupported or mismatched audio metadata before the macOS host interprets PCM, closing the archived HOST-05 advisory without changing accepted public behavior.

Purpose: prevent the host's fixed S16-native/interleaved/48000/1/mono assumptions from being applied to a different audio tuple.
Output: private host predicates, production guards, deterministic regressions and current local verification evidence.
</objective>

<context>
@AGENTS.md
@.planning/WORKFLOW.md
@.planning/STATE.md
@.planning/skills/libfuturo-workflow/SKILL.md
@include/libfuturo/libfuturo.h
@tests/installed-macos-host/LFHostSession.m
@tests/installed-macos-host/LFHostTests.m
@tests/installed-macos-host/LFHostAudioTests.m
@tests/installed-macos-host/CMakeLists.txt
@tests/installed-consumer/relocate-consumer.sh
@scripts/check.sh

Discovery level 0: public field definitions, existing host checks and deterministic installed-consumer patterns provide the needed evidence; no dependency or external integration is introduced. The helper header is new; its containing directory and all other cited source paths exist. The current build/check configuration registers installed_macos_host, which rebuilds a copied host source tree against relocated public artifacts and includes host_tracer and host_audio.

API coverage decision: check every field of the audio tuple consumed here: audio_encoding, audio_layout, audio_rate_numerator, audio_rate_denominator and audio_channels in both lf_profile and lf_run_result. Preserve the existing audio_valid and audio_produced_samples/capacity guards. Require exact integer field equality, including rejecting mathematically equivalent alternate rate representations. Other public API behavior, other audio formats/profiles, resampling and public API/ABI changes are outside this explicit quick-task scope.

Authority: one independent local quick task. Phase 9 remains blocked on its external receipt. Do not change its requirements, gate, position or authority. Do not operate in another repository, run hosted CI, qualify hardware, publish packages or create branches. Leave pre-existing tracked and untracked maintainer work unchanged and stage only task-owned changes.
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Guard the complete audio tuple and prove rejection plus the valid installed session</name>
  <files>tests/installed-macos-host/LFHostAudioMetadata.h, tests/installed-macos-host/LFHostSession.m, tests/installed-macos-host/LFHostTests.m</files>
  <behavior>
    - A profile with LF_AUDIO_S16_NATIVE, LF_AUDIO_INTERLEAVED, numerator 48000, denominator 1 and channels 1 passes; the corresponding run result passes.
    - With all other fields valid, unknown encoding and layout values fail independently for both structures; include zero and an unknown nonzero value.
    - With all other fields valid, numerator 0, 47999, 48001 and UINT32_MAX fail; denominator 0, 2 and UINT32_MAX fail; channels 0, 2 and UINT32_MAX fail, independently for profile and result.
    - A 96000/2 tuple fails despite describing the same arithmetic rate. A result with a wrong tuple fails even if the profile is valid; even when both structures share the same unsupported tuple they fail.
    - Result metadata rejection is independent of produced-sample count, including zero samples, so the zero-sample scheduling shortcut cannot bypass the metadata guard.
    - The existing pinned real-core tracer still proves initial 54-sample PCM, steady PCM, retained-frame immutability, capacity bounds, serialization and one-time destruction. Existing host_audio still proves the established output format, ordering and shutdown behavior.
  </behavior>
  <action>
    Add a small private header with pure static-inline predicates accepting const lf_profile and const lf_run_result pointers, using the public header and ordinary integer/enum equality. Keep the accepted tuple explicit in one shared internal predicate so profile and result validation cannot drift. Treat null inputs as invalid if the helpers accept pointers. This header is consumer-local and must not be installed or exported; it introduces no ABI, framework or dependency changes.

    Add deterministic table-driven negative and positive tests to LFHostTests.m using these same predicates. Construct otherwise-valid records and change exactly one field per negative case, with a descriptive failure that identifies the field and case. Establish a red result for the missing behavior before completing the guards, then retain the regressions. Run the metadata matrix before starting its asynchronous session so failures remain deterministic. Keep the established host_tracer success marker stable, printing it only after the new matrix and existing real-core assertions pass. The relocated route copies the whole host source directory, so the private header needs no source-list or public-package change.

    In profileIsSupported, require the profile predicate alongside the existing identity, video, cadence, extent and capacity constraints. This must execute immediately after successful lf_get_profile, before content loading, output allocation or any data interpretation based on this profile. Preserve the existing profile error completion and stopWithCompletion cleanup behavior.

    In advanceOne, require the result predicate in the existing validation block immediately after the public call returns and before scheduleSamples, NSData copying, LFHostFrame construction or publication. Require the accepted tuple unconditionally, including zero produced samples. Preserve the existing validity, sample-capacity and video checks and balanced advance-finished observer notification. Return NO on mismatch so existing startup and steady-session callers use their established failure/cleanup path; inspect both callers to verify this wiring. Do not turn a metadata violation into an audio-pool drop, retry, conversion, or silent continuation. Preserve owner-queue serialization and disarm/drain/destruction ordering.

    Review the final control flow to establish that every PCM-consuming branch is dominated by the guard and that both callers of advanceOne stop on failure. Pure-helper negative tests prove field rejection; this review proves connection to cleanup without adding broad API injection. Record this distinction in the summary rather than claiming fault-injected session cleanup. Do not change LFAudioOutput or the public structs.
  </action>
  <verify>
    <automated>ctest --test-dir build/check -R '^installed_macos_host$' --output-on-failure --no-tests=error</automated>
    <human-check>None. The executor owns local checks and source review; no maintainer listening or hardware action is required.</human-check>
  </verify>
  <done>The full tuple guards are present before profile use and every result PCM consumer; all metadata matrix cases pass through production predicates, and the freshly rebuilt installed real-core host and existing audio tests pass. Invalid tuples return through the established failure path. Public headers and the audio output implementation are unchanged.</done>
</task>

</tasks>

<threat_model>
## Trust boundaries

| Boundary | Description |
|----------|-------------|
| Public core metadata to native host | A trusted in-process core may return an unsupported or inconsistent declaration that the host must reject before interpreting its caller-owned PCM. This is validation, not containment of an in-process core failure. |

## STRIDE threat register

| Threat ID | Category | Component | Severity | Disposition | Mitigation plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-QAJD-01 | Tampering | Profile audio metadata | high | mitigate | Exact five-field predicate before content load/allocation; independent field and boundary regressions. |
| T-QAJD-02 | Tampering | Advance result and PCM consumer | high | mitigate | Validate all five result fields before scheduling/copy/publication, keep extent checks, and return through existing failure cleanup on mismatch. |
| T-QAJD-03 | Denial of service | Failed session cleanup | medium | mitigate | Reuse existing disarm, serialized owner drain, player/engine stop, instance destruction and buffer release; review startup and steady failure callers and retain lifecycle checks. |
| T-QAJD-SC | Tampering | Package installs | high | accept | No package-manager install or new dependency is permitted; existing declared public dependency configuration remains unchanged. |

ASVS level 1; unresolved high-severity findings block completion.
</threat_model>

<verification>
Run ./scripts/check.sh after the final code change. Its registered installed_macos_host route rebuilds the relocated consumer and runs host_tracer, host_audio and the native lifecycle checks; use that fresh canonical result to satisfy the task verification instead of redundantly running the entire relocated route again. Use the focused CTest command above for an earlier feedback loop only if needed. The installed route has an existing bounded timeout; preserve it and all report validation. If a native test window opens, wait for its harness and confirm its attributable test process/window exits before starting another check or closing out.

Inspect the final diff for unconditional guard ordering, use of the shared predicates, preserved failure cleanup and no unrelated edits. Record the exact commands, result/evidence locations and scope in the quick summary. Distinguish pure predicate rejection, installed happy-path proof, control-flow review and unrun fault-injected cleanup. Review and fix in-scope findings, then rerun relevant current checks after the final change; no hardware, hosted or sibling-repository actions.
</verification>

<source_audit>
| Source | Item | Coverage |
|--------|------|----------|
| GOAL | Quick task: prevent PCM interpretation with unsupported or mismatched metadata | Tracer: profile and result guards before use |
| REQ | Archived HOST-05 audio output advisory; active Phase 9 requirements unchanged | Tracer: exact accepted tuple and preserved audio behavior |
| RESEARCH | Existing public definitions, owner-queue lifecycle, relocated source copying and canonical host checks | Tracer and verification; no separate research artifact is needed for existing patterns |
| CONTEXT | Current task constraints: five-field tuple, boundary regressions, fail-closed behavior, no ABI/dependency/scope expansion | Behavior matrix, action and authority limits |
</source_audit>

<success_criteria>
Unsupported profiles and inconsistent results are refused before host PCM use; independent deterministic field/boundary tests and fresh canonical local checks pass. The valid selected profile and existing output path still work. Phase 9's external gate and all maintainer-owned changes are preserved. No user action is required for task-owned local verification.
</success_criteria>

<output>
Create .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md with delivered behavior, current check evidence, review outcome and evidence limits. Preserve Phase 9 as blocked while recording quick-task completion through the orchestrator's normal bookkeeping.
</output>
