# Quick 261104-dyr: Audio Metadata Failure Injection — Research

**Researched:** 2026-11-04  
**Domain:** Installed macOS host session tests  
**Confidence:** HIGH

## User Constraints

- Exercise unsupported audio profile and result metadata through `LFHostSession`.
- Verify rejection before PCM use and ordered cleanup.
- Use a private test seam; make no public API change and add no dependency.
- This research pass makes no product code changes and preserves unrelated untracked files.

## Summary

The remaining gap is integration coverage: the tracer checks the pure audio predicates directly, then runs only the valid pinned Muhtari session. The real session already checks profile metadata before reading content and result metadata before scheduling, copying, or publishing PCM; neither rejection path is fault-injected through `LFHostSession`. [VERIFIED: `.planning/STATE.md:27-28`; `tests/installed-macos-host/LFHostTests.m:137-201,229-230`; `tests/installed-macos-host/LFHostSession.m:212-229,275-324`]

**Recommendation:** add a per-session metadata mutation hook compiled only for `host_tracer`. Apply it to the real `lf_profile` immediately after `lf_get_profile` and to the real `lf_run_result` immediately after `lf_advance`, before the existing validation. Configure it through a test-only category/header, not `LFHost.h`. Use the existing `audioOutput:` injection point with a lightweight fake to count schedule/disarm/stop calls. This keeps the real installed core/session path while isolating the fault to metadata. [INFERENCE from the verified call and test-target structure: `tests/installed-macos-host/LFHostSession.m:130-148,560-575,272-298`; `tests/installed-macos-host/LFHost.h:80-90`; `tests/installed-macos-host/CMakeLists.txt:152-165`]

## Findings and Test Design

### Current behavior

- The accepted tuple is exact: `"LF_AUDIO_S16_NATIVE"`, `"LF_AUDIO_INTERLEAVED"`, `"48000U"`, `"1U"`, `"1U"`. The shared profile/result predicates check these same five fields and reject null inputs. [VERIFIED: `tests/installed-macos-host/LFHostAudioMetadata.h:7-30`]
- `openContentAtPath:` gets and validates the profile before calling the content reader, creating the core, loading content, or allocating output buffers. Profile rejection enters `stopWithCompletion:` and reports the profile error. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:522-581,603-617,661-698`]
- `advanceOne` releases the core-call reservation, validates the result tuple, and returns failure before `scheduleSamples`, observer PCM copying, frame creation, or publication. The rejection observer event carries `nil` frame/audio. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:239-324`]
- Shutdown calls `disarm`, cancels the timer, then on the owner queue stops audio, destroys an existing instance, frees both output buffers, emits the buffer-release event, and finally dispatches stop completions. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:725-787`]
- The existing tracer has a direct predicate matrix and one valid real-core session; it already checks that successful PCM matches the real-core oracle and that destruction occurs once. [VERIFIED: `tests/installed-macos-host/LFHostTests.m:137-201,272-331,408-469`]

### Minimal private seam

1. Add test-only mutation callbacks in a private `LFHostSession` category/header. Invoke the profile callback after `lf_get_profile` returns and the result callback after `lf_advance` returns, before their current guards. Keep callbacks instance-scoped and one-shot/configurable so concurrent sessions cannot share mutable fault state. [INFERENCE from serialized session flow: `tests/installed-macos-host/LFHostSession.m:77-110,155-176,560-575,265-283`]
2. Gate the hook implementation with a `LF_HOST_SESSION_TESTING` compile definition on `host_tracer` only; do not add selectors or fields to `LFHost.h`. CMake already compiles `LFHostSession.m` into `host_tracer` as a separate executable target. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:152-165`; `tests/installed-macos-host/LFHost.h:73-97`]
3. Reuse the current session observer for event recording. Pass a fake `LFAudioOutput` subclass through the existing initializer; override `scheduleSamples:count:`, `disarm`, and `stop` to record calls without constructing an AVFAudio engine. The host already accepts this injected object, and those methods are declared on the host-private wrapper. [VERIFIED: `tests/installed-macos-host/LFHost.h:80-90`; `tests/installed-macos-host/LFAudioOutput.h:32-45`; `tests/installed-macos-host/LFHostSession.m:143-165,290-297,744-760`]

### Required cases and assertions

- **Unsupported profile:** corrupt one tuple field after `lf_get_profile`. Expect `LFHostSessionErrorProfile`, no content read/load/create/advance/output allocation, no PCM scheduling, and the open failure callback only after audio stop and the release notification. No instance-destroy event should occur because the profile check precedes instance creation. [VERIFIED path/order: `tests/installed-macos-host/LFHostSession.m:560-581,603-617,661-698,725-787`]
- **Unsupported result with produced samples:** retain the valid profile and real successful `lf_advance`, then corrupt one result tuple field. Expect `LFHostSessionErrorAdvance`; `AdvanceFinished` must have nil frame/audio; the fake must see no scheduling; no frame handler/publication occurs. Assert cleanup order: audio disarm/stop, one instance destroy, output-buffer release, then open failure completion. [VERIFIED path/order: `tests/installed-macos-host/LFHostSession.m:275-324,688-698,725-787`]
- Also run the invalid-result case with `audio_produced_samples == 0U` to close the existing zero-sample boundary. The current predicate matrix constructs this case but does not route it through a session. [VERIFIED: `tests/installed-macos-host/LFHostTests.m:179-188`; `tests/installed-macos-host/LFHostSession.m:275-289`]
- The enum values needed for explicit error/event assertions are `"LFHostSessionErrorProfile = 2,"`, `"LFHostSessionErrorAdvance = 7,"`, `"LFHostSessionEventInstanceDestroyed = 3,"`, `"LFHostSessionEventOutputBuffersAllocated = 8,"`, and `"LFHostSessionEventOutputBuffersReleased = 12,"`. [VERIFIED: `tests/installed-macos-host/LFHost.h:36-60`]

## Alternatives and Pitfalls

- Direct predicate-only cases already exist and cannot prove the session error, PCM-use ordering, or cleanup path; do not treat an expanded matrix alone as closing this gap. [VERIFIED: `tests/installed-macos-host/LFHostTests.m:137-201`; `.planning/STATE.md:27-28`]
- A replacement/mock core or linker wrapping of `lf_get_profile`/`lf_advance` would provide injection but moves away from the existing installed real-core session and adds more build/link coupling. Prefer post-call metadata mutation in the test build. [INFERENCE from the real-core target/link definition: `tests/installed-macos-host/CMakeLists.txt:152-165`]
- The release notification is emitted even on profile rejection, before any output buffers were allocated; assert the absence of the allocation event instead of interpreting release notification as proof that buffers existed. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:661-681,765-774`]
- A positive-sample invalid result is needed to make the fake audio output prove no PCM was scheduled. The zero-sample scenario separately proves invalid metadata is rejected even when no sample scheduling would otherwise occur. [INFERENCE from `tests/installed-macos-host/LFHostSession.m:275-298`]

## Focused Verification

- Add assertions to `host_tracer`, which runs both the predicate checks and the installed real-core session. Its CTest marker is defined in the installed-host CMake file. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:152-165,264-272`]
- During implementation, run the nested relocated-host CTest filtered to `host_tracer` for fast feedback, then run `./scripts/check.sh` after the final change because the project uses it as the canonical local/CI check. Do not claim the broader route from the focused tracer run alone. [VERIFIED: `.planning/config.json` (`workflow.test_command`); `scripts/check.sh:1-12`; `tests/installed-macos-host/CMakeLists.txt:264-272`; recommendation aligned with `AGENTS.md:37-40` and `.planning/WORKFLOW.md:31-38`]
- Keep the final evidence limited to the selected installed macOS profile; existing project state says Phase 9 remains stopped on its external receipt gate. [VERIFIED: `.planning/STATE.md:5-8,27-35`]

## Project Constraints (from AGENTS.md)

- Keep this change inside the host test seam; no public API change, no dependency, and no widening of the accepted in-process trust model. [VERIFIED: task scope; `AGENTS.md:26-32`]
- Preserve real-core behavior at the installed consumer boundary and report the exact checks run; do not infer broader platform or hardware qualification. [VERIFIED: `AGENTS.md:27,37-40`; `.planning/STATE.md:27-35`]
- Run agent-owned checks with deterministic fixtures; preserve unrelated files and avoid unrelated repository operations. [VERIFIED: `AGENTS.md:37-41`; `.planning/WORKFLOW.md:31-38`]
- Keep Phase 9's external stop unchanged; this is an independent GSD Quick follow-up. [VERIFIED: `.planning/STATE.md:5-8,27-35`; `.planning/WORKFLOW.md:10-18`]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | The project can add a target-specific test compile definition for `host_tracer` without affecting the installed app target. | Minimal private seam | If target compilation is shared in a future build refactor, test hooks could leak into the app; retain a build check or use a separately compiled test wrapper. |

**Research note:** No code, dependency, or test was changed or run in this pass.
