# Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery - Research

**Researched:** 2026-11-07  
**Domain:** C17 native emulator adapter, host-owned save/checkpoint storage, CMake/CTest consumer qualification  
**Confidence:** HIGH for repository seams and accepted boundaries; MEDIUM for pinned native-core behavior pending the phase's end-to-end proof

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **D-01:** Bind cross-process acceptance to the envelope version, exact LibFuturo and Nesturbator builds, native state format, profile, effective configuration/options, and exact loaded-content identity. The successful-load epoch remains per-instance state and is not cross-process identity. Reject malformed, truncated, corrupt, or mismatched checkpoints before receiver mutation.
- **D-02:** Preserve independent Process B continuation, the complete active battery span, B's own generation value, and the exact selected host-save bytes and acknowledgment after every refused restore. Use the pinned core's validate-before-apply behavior only for the exact approved route; do not claim authentication or broader core compatibility.
- **D-03:** Keep the approved A/B sequence: capture S2 with R2 in A; commit distinct selected save R3; close the checkpoint and exit A orderly; load matching content and import R3 in B before positive guest work; restore S2 to R2. Do not compare A's and B's generation counters or treat a guest counter as a durable save revision.
- **D-04:** Preserve the host file and acknowledgment at R3 through restore and a controlled pre-rename staging-write failure. Advance the acknowledgment only after an explicit successful commit of R2 has been reopened and verified for identity, extent, and payload. Revision IDs, save history, post-rename recovery, and crash recovery are not part of this phase.
- **D-05:** Require both source and relocated installed public consumers for the exact Nesturbator `v0.1.12` / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, `nesturbator-ntsc-v1`, `nesturbator-default`, generated battery-backed MMC1 fixture, and local macOS arm64 artifacts. Qualification must fail closed on missing, mismatched, failed, skipped, or wrong-oracle evidence.
- **D-06:** Align the public header, shared contract, and Nesturbator profile with the selected workflow and its limits. Keep the existing API surface and dependency tree unless implementation evidence demonstrates a concrete need to change either.

### the agent's Discretion
- Choose fixture values and instruction details, private test controls, process-mode names, report fields, and how to extend the existing supervisor and source/installed consumers while retaining every accepted observable boundary.
- Follow the approved recommendations through planning, implementation, agent-run verification, review, and v1.7 closeout without asking for routine per-step approvals. Keep the existing scope, external-operation, hardware, release, and publication limits in force.
- Prefer existing understandable helpers and a small dependency surface. Add a dependency only if concrete implementation evidence shows that copying or owning a small helper is the less safe or more costly choice.

### Deferred Ideas (OUT OF SCOPE)
No new ideas were added. Existing exclusions remain: crash, abrupt-exit, power-loss, `fsync`, and post-rename uncertain-readback recovery; other cores, builds, profiles, formats, platforms, and architectures; cross-profile saves; revision IDs or save history; stable ABI/snapshot format; Playstead/browser/hardware qualification; upstream or sibling-project work; and the separate blocked v1.3 gameplay gate.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| SNAP-14 | A host can capture battery-backed machine state in Process A, successfully write and close a host-managed checkpoint, exit orderly, then reopen and restore it in a fresh Process B instance using the exact same LibFuturo/core build, native format, profile, effective configuration/options, and loaded-content identity. | Extend the existing A/B supervisor and public consumers with the battery fixture and host save file; retain ordered close/exit/reopen evidence. |
| SNAP-15 | A cross-process checkpoint is accepted only when its stable identity matches the envelope version, exact LibFuturo/core builds, native state format, profile, effective configuration/options, and exact loaded-content digest; the per-instance successful-load epoch is not used as cross-process identity. A mismatch is rejected before receiver mutation. | Reuse adapter envelope preflight and add positive fresh-process proof plus mismatched identity controls. |
| SNAP-16 | A valid restore in Process B restores both machine continuation and the captured battery bytes. Source and relocated installed consumers compare the independent literal frame, tick, video and audio expectations and the complete expected battery span; any generation check is relative only to Process B's own pre-restore value and follows the exact profile rule. | Reuse the independent battery oracle and assert the complete span and Process B-local generation rule at both consumer boundaries. |
| SAVE-09 | When Process A captures snapshot S2 with battery media R2 and later commits a distinct newer host-selected payload R3, Process B can validate and import R3 after content load and before positive guest work, then restore S2 to R2 while leaving the host-selected save file and acknowledgment exactly at R3 until an explicit host commit. | Compose existing host save envelope validation/import with fresh-process restore; observe R3 file and acknowledgment before and after restore. |
| SAVE-10 | A controlled pre-rename staging-write failure while committing restored media leaves the selected R3 file and host acknowledgment unchanged. A later successful commit of R2 is reopened and verified by exact identity, extent and payload before the host acknowledgment advances. Distinct payload bytes represent distinct revisions; revision IDs and save history are not required. | Reuse staging-write failure, temp-file cleanup, exact reopen/readback, then publish the host acknowledgment only after readback succeeds. |
| SNAP-17 | Process B refuses malformed, truncated, corrupt, wrong-build/profile/configuration or wrong-content checkpoint data before mutation. Each refusal preserves independent continuation, the complete active battery span, Process B's generation value, and the exact host-selected save bytes and acknowledgment. | Extend the refusal matrix to run with B's selected R3 save active; verify all state dimensions rather than relying on returned status. |
| QUAL-03 | Source and relocated installed LibFuturo consumers both prove the accepted A/B battery-backed workflow against the exact Nesturbator pin/profile/configuration, generated fixture and identity-bound local macOS arm64 artifacts. Missing, mismatched, failed, or wrong-oracle evidence does not qualify. | Register source and relocation results in the canonical required-result inventory and bind route/package identities and independent oracle markers. |
| DOC-03 | The public contract and Nesturbator profile explain battery-backed fresh-process restore, host-owned checkpoint/save files, import-before-advance, per-instance guest generation versus host-selected payload/acknowledgment, and the exact orderly-restart and compatibility limits consistently. | Reconcile the existing public header, shared contract, and profile language; update the fixture narrative too if it would otherwise retain a contradictory same-process-only statement. |
</phase_requirements>

## Summary

This is a composition and qualification phase. Phase 12 already has the generated battery fixture, literal media oracle, same-instance snapshot/save custody, pre-rename failure, and successful reopen/readback helpers. Phase 13 already has a separate-process supervisor, identity-bound snapshot envelope, source consumer, relocated installed consumer, artifact identity reporting, and refusal controls. Phase 14 should join those two proven workflows at their existing seams rather than add a second snapshot or save format. [VERIFIED: `.planning/workstreams/machine-state/phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-CONTEXT.md:86-101`; `tests/nesturbator_session.c:4781-5070`; `tests/nesturbator_fresh_process_supervisor.sh:1-80`; `CMakeLists.txt:595-627`]

The current adapter already gates battery snapshot operations on the full generated fixture and exact core build, serializes the stable identity fields, and only publishes adapter continuation after the native restore succeeds. The qualification gap is the end-to-end battery-backed A/B journey: current fresh-process consumers use a battery-free fixture, while current battery save recovery stays in one process. The profile, contract, and public header still expressly limit the battery-backed path to same-instance restore, so documentation must change with the qualification result. [VERIFIED: `src/nesturbator_adapter.c:74-85,110-121,254-289,817-835,905-1019`; `tests/nesturbator_session.c:3003-3201,4781-5070`; `docs/nesturbator-profile.md:185-193`; `docs/contract.md:192-199,232-236`; `include/libfuturo/libfuturo.h:223-231`]

**Primary recommendation:** Extend the existing source and installed Process A/B consumers and shared supervisor with the exact battery-backed fixture and host save file; prove every required ordering, refusal, readback, and identity boundary through `./scripts/check.sh`. Keep the API, envelope, trusted in-process deployment, dependency tree, and exact qualification scope unchanged unless a measured failure demonstrates a necessary code change. [VERIFIED: `.planning/workstreams/machine-state/phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-CONTEXT.md:20-35,86-101`; `.planning/workstreams/machine-state/ROADMAP.md:44-68`; `scripts/check.sh:229-255,472-488`]

### Existing evidence and stale statements

- v1.7's scope research is still the right design rationale for R2→R3→restore-to-R2, but its header says the requirements await approval; current requirements, state, roadmap, and Phase 14 context show approval and planning status. Treat that status line as stale. [VERIFIED: `.planning/workstreams/machine-state/milestones/v1.7-RESEARCH.md:1-5`; `.planning/workstreams/machine-state/REQUIREMENTS.md:1-5`; `.planning/workstreams/machine-state/ROADMAP.md:36-48`; `.../14-CONTEXT.md:3-4`]
- Existing fixture documentation says the battery-backed route does not expand the same-process boundary. Update that current route description along with the header, contract, and profile, or clearly mark it as Phase 12 historical scope; otherwise adopters receive conflicting guidance after Phase 14. [VERIFIED: `docs/nesturbator-save-fixture.md:38-46`; `docs/nesturbator-profile.md:185-193`; `include/libfuturo/libfuturo.h:223-231`]
- No Phase 14 result currently exists: the active roadmap marks it not started and the requirement trace lists all eight as not started. This research makes no qualification claim. [VERIFIED: `.planning/workstreams/machine-state/ROADMAP.md:38-55`; `.planning/workstreams/machine-state/REQUIREMENTS.md:44-61`]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Snapshot envelope validation and machine restore | API / Backend (native LibFuturo adapter) | Core | The adapter validates LibFuturo identity/bounds before calling Nesturbator and commits continuation fields only after native acceptance. [VERIFIED: `src/nesturbator_adapter.c:905-1019`] |
| Battery RAM semantics | Core | API / Backend | The pinned core's native state includes cartridge RAM; LibFuturo controls only the exact qualified fixture route and reports profile-defined media generation. [CITED: `https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h`; VERIFIED: `src/nesturbator_adapter.c:817-835,1042-1109`] |
| Checkpoint and save files, validation, acknowledgment | Host / Consumer | Local storage | The host owns bytes, file I/O, save envelope identity, and acknowledgment; restore itself does not update them. [VERIFIED: `docs/contract.md:121-142`; `include/libfuturo/libfuturo.h:239-243`] |
| Process ordering and qualification evidence | Build / Test harness | Installed consumer | The supervisor owns A/B launch order, exit checks, timeout handling, and identity-bound evidence; relocation checks package use outside checkout/build paths. [VERIFIED: `tests/nesturbator_fresh_process_supervisor.sh:1-80,150-205`; `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake:1-146`] |

## Standard Stack

No new external package is required or approved. Use the existing native public C API, CMake/CTest project, source/installed C consumers, and POSIX shell supervisor; this matches the locked dependency decision. [VERIFIED: `14-CONTEXT.md:28-35`; `CMakeLists.txt:1-10,595-627`]

| Component | Existing version / setting | Purpose | Evidence |
|---|---|---|---|
| C language | C17 | Adapter and consumer implementation | `CMakeLists.txt` states `set(CMAKE_C_STANDARD 17)` and `set(CMAKE_C_STANDARD_REQUIRED ON)`. [VERIFIED: `CMakeLists.txt:1-8`] |
| CMake | Minimum 3.25; local 4.4.3 | Build, package install, CTest, and relocatable-consumer harness | `cmake_minimum_required(VERSION 3.25)`; local tool probe reported CMake 4.4.3. [VERIFIED: `CMakeLists.txt:1-10`; local environment probe] |
| Apple Clang | Local 21.0.1 | Local macOS arm64 C compiler | Local `clang --version` probe. The project build chooses this compiler through `scripts/check.sh`. [VERIFIED: local environment probe; `scripts/check.sh:186-194`] |
| CTest + shell harness | Existing project registration | Required source checks and A/B process lifecycle | The canonical test inventory and fresh-process test are registered in CMake and checked by `scripts/check.sh`. [VERIFIED: `CMakeLists.txt:595-627`; `scripts/check.sh:229-255,490-500`] |

**Installation:** No new install command or package. Build through the existing canonical `./scripts/check.sh`; it configures the project, runs required CTests, and runs the relocated installed consumer route. [VERIFIED: `.planning/config.json:42`; `scripts/check.sh:186-255,452-488`]

**Package legitimacy:** Not applicable; this phase installs no new external package. [VERIFIED: `14-CONTEXT.md:28-30`; `REQUIREMENTS.md:38-42`]

## Architecture Patterns

### System flow (ASCII)

```text
Source consumer OR relocated installed consumer
  Process A: load exact generated MMC1 content
    -> copy/record R2 -> capture S2 -> advance to R3
    -> commit selected R3 save -> write/close checkpoint -> destroy/exit 0
  supervisor: require close evidence + A exit 0 before launching B
  Process B: fresh instance -> load matching content -> validate/import R3
    -> refusal controls preserve B and R3 -> restore S2 to R2
    -> check literal continuation + full battery span
    -> injected pre-rename failure preserves R3/ack
    -> explicit R2 commit -> reopen/verify -> advance acknowledgment
  report validator: bind route, target, fixture, LibFuturo/core/package artifacts,
    events, statuses, refusal vector, oracle, and save readback; fail closed
```

Each process mode should own one lifetime and use public `lf_*` calls. Keep file operations and durable acknowledgment in the consumer; keep native state in the adapter/core. The established supervisor already waits for Process A, checks its checkpoint close marker and exit, then starts Process B. [VERIFIED: `tests/nesturbator_fresh_process_supervisor.sh:150-205,257-291`; `docs/contract.md:121-142,192-212`]

### Recommended project structure

```text
src/nesturbator_adapter.c                         # exact battery route + envelope (change only if proof requires)
tests/nesturbator_session.c                       # public source A/B modes and literal oracle
tests/installed-consumer/nesturbator_session.c    # same public installed-consumer behavior
tests/nesturbator_fresh_process_supervisor.sh      # A/B ordering, close/exit, timeout and evidence
tests/installed-consumer/relocate-consumer.sh      # isolated package installation and report
cmake/ExpectNesturbatorFreshProcessSnapshot.cmake  # source route identity-bound report
cmake/ValidateRequiredResults.cmake                # fail-closed evidence aggregation
docs/{contract,nesturbator-profile,nesturbator-save-fixture}.md
```

These are existing files and extension seams, not a prescribed new directory tree. [VERIFIED: `14-CONTEXT.md:59-75`; `CMakeLists.txt:595-627`; `scripts/check.sh:452-488`]

### Pattern 1: Compose existing A/B consumer modes

**What:** Add battery-backed state and selected-save path inputs to the public consumer modes and supervisor while keeping A and B separate processes. A must finish the exact checkpoint close, selected R3 commit, instance destruction, and successful exit before B starts. [VERIFIED: `14-CONTEXT.md:9-11,86-101`; `tests/nesturbator_fresh_process_supervisor.sh:150-205`]

**When to use:** For each source and relocated installed route; do not use an in-process simulation as the fresh-process oracle. [VERIFIED: `REQUIREMENTS.md:19,31`; `13-CONTEXT.md` A/B decisions]

### Pattern 2: Commit host acknowledgment only after readback

**What:** Stage to a sibling temporary path, perform the controlled partial-write failure before rename, and verify the selected file and in-memory acknowledgment still describe R3. On the successful R2 path, reopen and verify envelope identity, exact extent, and every payload byte before changing the acknowledgment. Current helper updates its acknowledgment only after `acknowledge_committed_save` has reopened and checked the selected file. [VERIFIED: `tests/nesturbator_session.c:2201-2262,2265-2329,2348-2365`; `docs/contract.md:133-142`]

**When to use:** For both host-save commits within A/B. Do not infer preservation for failure after rename or uncertain readback. [VERIFIED: `REQUIREMENTS.md:25-26,38-42`; `14-CONTEXT.md:24-30`]

### Pattern 3: Refusal proof uses state oracles, not status alone

For each refused candidate, assert active continuation, complete battery span, B-local generation, selected save bytes, and acknowledgment remain unchanged. Continue from the receiver with independent literals to prove behavior; do not treat a returned error code as the only oracle. [VERIFIED: `14-CONTEXT.md:20-22,92-95`; `docs/contract.md:215-227`]

### Anti-patterns to avoid

- Comparing A's generation count to B's or using a core generation token as a durable save revision. [VERIFIED: `REQUIREMENTS.md:21,25`; `docs/contract.md:123-131`]
- Importing R3 after positive guest work, or restoring S2 before testing the R3 custody boundary. [VERIFIED: `REQUIREMENTS.md:25`; `include/libfuturo/libfuturo.h:271-275`]
- Testing only a sentinel battery byte, reusing the battery-free checkpoint fixture, or comparing two executions of the same restore implementation instead of literal frame/tick/video/audio/media expectations. [VERIFIED: `REQUIREMENTS.md:21,30`; `docs/nesturbator-save-fixture.md:23-28,62-75`]
- Generalizing eligibility from mapper or media extent rather than matching the complete generated fixture; the adapter compares the full fixture content and pinned build. [VERIFIED: `src/nesturbator_adapter.c:110-121,254-289`]
- Claiming crash, abrupt-exit, power-loss, `fsync`, or post-rename uncertain-readback safety based on orderly close and one pre-rename failure control. [VERIFIED: `REQUIREMENTS.md:38-42`; `docs/contract.md:192-199`]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Native machine serialization | A second C struct dump, state format, or host wrapper that bypasses the API | Existing opaque snapshot APIs and pinned Nesturbator native state | The native state contains the battery RAM; the adapter already owns envelope validation and commit-after-native-success. [CITED: pinned `nesturbator.h`; VERIFIED: `src/nesturbator_adapter.c:895-902,1002-1019`] |
| Content hashing and envelope identity | New hash dependency or second identity scheme | Existing SHA-256 content identity and envelope fields | Current load and restore already compute/store/compare the digest and bounds. [VERIFIED: `src/nesturbator_adapter.c:422-448,937-1000`] |
| Host save history/revision IDs | Journal, revision counter, or history store | Distinct payload bytes plus exact selected-file readback and acknowledgment | Both requirements and the shared contract explicitly accept this simpler model. [VERIFIED: `REQUIREMENTS.md:25-26`; `docs/contract.md:133-142`] |
| General recovery guarantees | Startup journal or rollback-after-rename system | The accepted pre-rename failure and explicit successful readback only | Broader recovery is out of scope and has no acceptance oracle in this phase. [VERIFIED: `REQUIREMENTS.md:34-42`] |

## Common Pitfalls

1. **R3 is not the checkpoint's media.** A captures S2 at R2, then commits R3. B imports R3, then S2 restores guest memory to R2; the R3 host file and acknowledgment must remain unchanged. [VERIFIED: `REQUIREMENTS.md:19,25-26`]
2. **Import ordering is observable.** Load matching content and validate/import R3 before any positive B guest advance; the public API explicitly permits import only after load and before that advance. [VERIFIED: `include/libfuturo/libfuturo.h:271-275`; `docs/contract.md:147-152`]
3. **Per-instance generation is not cross-process identity.** Preserve B's own pre-restore value and apply the exact profile delta; do not compare it to A. [VERIFIED: `14-CONTEXT.md:20-26`; `src/nesturbator_adapter.c:133-145,1042-1077`]
4. **Pre-rename failure is a narrow claim.** The existing injected failure writes a prefix to a temporary file and exits before rename; it does not establish that the prior file survives a failure after rename. [VERIFIED: `tests/nesturbator_session.c:2234-2262`; `REQUIREMENTS.md:26,38-42`]
5. **Installed consumer evidence must be about installed artifacts.** Relocation isolates checkout/build/staging paths and reports installed package hashes; source success or an installed executable that still resolves to source libraries is insufficient. [VERIFIED: `14-CONTEXT.md:92-101`; `tests/installed-consumer/relocate-consumer.sh:201-205`; `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake:119-146`]
6. **Documentation has current contradictory statements.** The battery route is still documented as same-instance-only in the header, shared contract, profile, and fixture narrative. Update the accepted contract locations and remove the fixture narrative contradiction. [VERIFIED: `include/libfuturo/libfuturo.h:223-226`; `docs/contract.md:192-199,232-236`; `docs/nesturbator-profile.md:185-193`; `docs/nesturbator-save-fixture.md:40-46`]

## Code Examples

The following is an acceptance-flow sketch, not a new storage API. Keep the values from the locked Phase 14 requirements; all state names and ordering below are stated there verbatim. [VERIFIED: `REQUIREMENTS.md:19-32`]

```text
Process A:
  load the exact fixture and configuration
  copy and assert the full R2 media span
  capture S2
  advance once, copy R3, commit selected save, reopen and verify its acknowledgment
  write S2, require successful close, destroy instance, exit successfully

Supervisor:
  require A close marker and status 0 before launching B

Process B:
  load matching content/configuration; read and validate selected save R3
  import R3 before positive guest work
  run malformed/truncated/corrupt/identity refusal cases with full preservation checks
  restore S2; assert complete R2 media span and independent continuation literals
  inject pre-rename staging failure; assert R3 file and acknowledgment are unchanged
  commit R2; reopen and verify identity, extent, and payload before acknowledgment change
```

An independent replay after the restore has literal expectations: three cumulative frames, 2,144,280 cumulative NES half-master ticks, RGB `0x5A5A5A`, 799 zero-valued mono audio samples, and a complete battery span. The fixture document states these are literals rather than values derived from running the restore path. The planner should retain that existing oracle in both consumers and check the complete span, not its first byte alone. [VERIFIED: `docs/nesturbator-save-fixture.md:23-28,62-75`; `REQUIREMENTS.md:21`]

## State of the Art

| Existing proof | Phase 14 addition | Limit |
|---|---|---|
| Same-process battery restore plus host save recovery; battery-free A/B fresh-process restore. [VERIFIED: `v1.7-RESEARCH.md:15-24`] | Compose those workflows for one exact battery-backed A/B route, both consumer boundaries, and exact save custody. [VERIFIED: `ROADMAP.md:44-68`] | Does not establish additional core/profile/build/platform compatibility or crash durability. [VERIFIED: `REQUIREMENTS.md:34-42`] |

**Stale current guidance:** `include/libfuturo/libfuturo.h`, `docs/contract.md`, `docs/nesturbator-profile.md`, and `docs/nesturbator-save-fixture.md` still describe fresh-process restore as battery-free-only or battery-backed-same-instance-only. They should describe the newly qualified exact route only after both consumer results pass, preserving all limitations. [VERIFIED: `include/libfuturo/libfuturo.h:206-231`; `docs/contract.md:192-199,232-236`; `docs/nesturbator-profile.md:185-193`; `docs/nesturbator-save-fixture.md:40-46`]

## Project Constraints (from AGENTS.md)

- Keep the selected project identity as independent `libfuturo`; call the core/repository Nesturbator. Do not imply affiliation, compatibility, or superiority without evidence. [VERIFIED: `AGENTS.md:24,28`]
- Retain one canonical core implementation with a thin adapter; keep the accepted trusted core linked in-process. No native plugin isolation or crash-containment claim is in scope. [VERIFIED: `AGENTS.md:26-31`]
- Keep ownership, guest time, lifetimes, errors, limits, and side effects explicit. Keep guest battery media, host-selected persistent save, machine snapshot, and host acknowledgment distinct. [VERIFIED: `AGENTS.md:30`; `docs/contract.md:121-142,201-212`]
- Prefer the existing small dependency surface. Any dependency addition needs concrete evidence; any copied helper needs provenance, license, and maintenance ownership. [VERIFIED: `AGENTS.md:32`; `14-CONTEXT.md:28-35`]
- Keep public checks reproducible from this checkout and declared public dependencies; do not search unrelated local repositories or modify/operate on sibling repositories. [VERIFIED: `AGENTS.md:40`; `14-CONTEXT.md:28-35`]
- Use generated or licensed fixtures; keep ROM/BIOS/commercial content, secrets, PII, and raw saves out of tracked files/logs. Verify rights/notices for new copied content. [VERIFIED: `AGENTS.md:41`; `docs/nesturbator-save-fixture.md:1-8,100-109`]
- Verify through the shipped public consumer and installed artifact boundary, include error/boundary and negative controls, and report unrun/unsupported/failed checks accurately. Do not mark unrun work complete. [VERIFIED: `AGENTS.md:36-40`]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | The pinned upstream header is treated as a medium-confidence source citation; its all-or-nothing native-loader contract still needs the accepted public consumer refusal proof in this phase. | Architecture / sources | Relying on native validation alone could leave receiver-mutation behavior unproved. |

No new product or compatibility assumption is needed. The exact end-to-end result remains unmeasured until the Phase 14 agent runs the approved checks. [VERIFIED: `ROADMAP.md:38-55`; `REQUIREMENTS.md:44-61`]

## Execution Acceptance Outcomes — Resolved for Planning

There are no unresolved design questions that block planning. The two outcomes below are agent-owned execution and verification obligations, not maintainer choices or advance qualification claims.

1. **Battery-backed A/B route result: UNMEASURED until Phase 14 verification.** Both the source public consumer and the independently relocated installed public consumer remain required acceptance runs for the exact approved journey. Each must prove the literal continuation, complete battery span, refusal-preservation vectors, selected-save custody and explicit verified commit through the canonical gate. Neither existing core behavior nor one consumer's result qualifies the other route. [VERIFIED: `ROADMAP.md:38-55`; `REQUIREMENTS.md:19-32`]
2. **Adapter change decision: use the existing adapter unless the source consumer end-to-end test demonstrates a concrete adapter defect.** The current adapter already admits the exact battery fixture through its snapshot-size gate and checks stable identity before native load. Begin with consumer/harness composition; `src/nesturbator_adapter.c` changes only in response to that demonstrated defect. Any such change remains limited to the approved identity-bound Nesturbator battery route and must be covered by both source and relocated installed consumers and their complete negative/refusal-preservation vectors. Whether a change is needed remains unmeasured until the source end-to-end run; no change or passing result is presumed. [VERIFIED: `src/nesturbator_adapter.c:817-835,905-1019`; `ROADMAP.md:38-55`]

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|---|---|---:|---|---|
| macOS arm64 host | Accepted qualification boundary | Yes | `Darwin arm64` (`uname -sm`) | None; another target would not qualify. |
| C compiler | Source and installed consumers | Yes | Apple Clang 21.0.1 | None for this exact local target. |
| CMake / CTest | Canonical configure, build, test, relocation | Yes | CMake 4.4.3; project minimum 3.25 | None needed in this environment. |
| `shasum` | Artifact and checkpoint digests | Yes | 6.02 | Existing scripts also recognize `sha256sum` on other targets. |

These are environment probes only; no build or test was run during research. [VERIFIED: local `uname`, `clang --version`, `cmake --version`, and `shasum --version` probes]

## Validation Architecture

The project config enables Nyquist validation and security enforcement, and sets `./scripts/check.sh` as its canonical test command. [VERIFIED: `.planning/config.json:21-52`]

### Test framework

| Property | Value |
|---|---|
| Framework | CMake/CTest; native C consumer assertions and shell process supervisor. [VERIFIED: `CMakeLists.txt:1-10,595-627`] |
| Config file | `CMakeLists.txt` and the scripts it registers. [VERIFIED: `CMakeLists.txt:1-10,595-627`] |
| Quick existing source check | `ctest --test-dir build/check -R nesturbator_battery_snapshot_recovery --output-on-failure` (current same-process battery coverage only). [VERIFIED: `CMakeLists.txt:739-745`; `scripts/check.sh:229-255`] |
| Full canonical command | `./scripts/check.sh`; includes required CTests and source/relocated installed consumers. [VERIFIED: `.planning/config.json:42`; `scripts/check.sh:186-255,452-488`] |

### Requirement-to-test map

| Requirement | Observable check / type | Existing seam | Phase 14 gap |
|---|---|---|---|
| SNAP-14, SAVE-09 | Separate A/B process integration; A close/exit precedes B; R3 imported before advance and retained after restore. | `nesturbator_fresh_process_snapshot`, relocation fresh-process route, battery fixture/save helpers. [VERIFIED: `CMakeLists.txt:595-627`; `scripts/check.sh:472-488`] | Both routes currently combine fresh process with battery-free content and battery save recovery with one process; add the battery-backed composition. |
| SNAP-15, SNAP-17 | Adapter/unit and consumer refusal checks; independent unchanged-state oracle after each refusal. | `nesturbator_snapshot_refusals`, `exercise_battery_snapshot_refusal_cases`, native restore test seam. [VERIFIED: `CMakeLists.txt:629-634`; `tests/nesturbator_session.c:3406-3535,3610-3782`] | Run the refusal vector in Process B with R3 selected; include full battery, generation, continuation, save, and acknowledgment. |
| SNAP-16 | Public source and installed consumer; literal frame/tick/video/audio plus entire battery payload. | `battery_snapshot_advance_literal` and fixture's independent literals. [VERIFIED: `tests/nesturbator_session.c:3226-3327`; `docs/nesturbator-save-fixture.md:62-75`] | Apply to the fresh B path, compare B-local generation only. |
| SAVE-10 | Controlled pre-rename failure and successful reopen/readback; integration and negative control. | `stage_save_envelope`, `acknowledge_committed_save`, current battery recovery test. [VERIFIED: `tests/nesturbator_session.c:2201-2329,5015-5070`] | Preserve R3 across B's failure and delay ack until explicit R2 readback. |
| QUAL-03 | Identity-bound source and relocated installed reports; fail on missing, skipped, failed, mismatched, or wrong-oracle result. | CMake required-result inventory, source report, relocation report and validator. [VERIFIED: `CMakeLists.txt:595-627`; `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake:65-146`; `cmake/ValidateRequiredResults.cmake`] | Add distinct Phase 14 required result rows/markers; don't let older battery-only or battery-free result satisfy them. |
| DOC-03 | Documentation contract review plus traceability check. | Public header, shared contract, Nesturbator profile, fixture narrative. [VERIFIED: `include/libfuturo/libfuturo.h:199-243`; `docs/contract.md:121-142,177-244`; `docs/nesturbator-profile.md:150-247`] | Replace same-instance-only wording consistently and retain the exact orderly-restart limits. |

**Sampling:** Run focused source tests during implementation, both source and relocation routes after harness changes, then the canonical `./scripts/check.sh` after the final change. No tests were run for this research report. The workflow defaults require agent-owned validation and zero routine user-run UAT. [VERIFIED: `.planning/WORKFLOW.md` “Plan verification early”; `14-CONTEXT.md:105-110`]

## Security Domain

`security_enforcement` is enabled in project configuration. The phase consumes host-owned checkpoint/save bytes and validates identity, extents, and payload; it does not add authentication, remote access, accounts, or a trust boundary around the linked core. [VERIFIED: `.planning/config.json:50-52`; `docs/contract.md:133-152,201-244`; `AGENTS.md:29-31`]

### Applicable ASVS categories

| Category | Applies | Standard control for this phase |
|---|---|---|
| V2 Authentication | No | No authentication flow is added. |
| V3 Session Management | No | Process A/B identity is a test lifecycle, not a user session. |
| V4 Access Control | No | No authorization surface is added. |
| V5 Input Validation | Yes | Preflight magic/version/extent/identity/bounds before core restore; verify save envelope and exact media extent before import. [VERIFIED: `src/nesturbator_adapter.c:923-1001`; `docs/contract.md:147-152,201-227`] |
| V6 Cryptography | Limited | Reuse SHA-256 and native CRC only for content identity/corruption detection; never describe an unkeyed digest as authentication. [VERIFIED: `docs/contract.md:240-244`; `14-CONTEXT.md:20-22`] |

### Threat patterns

| Pattern | STRIDE | Mitigation |
|---|---|---|
| Corrupt, truncated, or wrong-identity checkpoint | Tampering | Reject before receiver mutation; prove continuation, full battery span, generation, and host save/ack remain unchanged. [VERIFIED: `REQUIREMENTS.md:20,30`; `docs/contract.md:201-227`] |
| Oversized or malformed extent | Denial of service / memory safety | Enforce exact current extent and existing snapshot bounds before allocation/native entry. [VERIFIED: `src/nesturbator_adapter.c:26-27,926-968`] |
| Confusing guest battery state with durable save | Tampering / repudiation | Keep selected save and acknowledgment host-owned, compare exact bytes, and acknowledge only after reopen/readback. [VERIFIED: `docs/contract.md:121-142`] |
| Treating the linked core as isolated | Elevation of privilege | Preserve current trusted in-process model; error handling is not containment. [VERIFIED: `AGENTS.md:29-31`; `docs/contract.md:242-244`] |

## Sources

### Primary project sources (HIGH confidence)

- Phase 14 context, requirements, active roadmap, state, and maintainer workflow: exact scope, status, exclusions, authorization, and expected evidence.
- Public contract, header, Nesturbator profile, generated save fixture, and adapter: ownership, existing stable identity checks, exact fixture gate, save helper semantics, and stale documentation.
- Source/installed consumers, process supervisor, CMake registration, relocation script, required-result validator, and `scripts/check.sh`: existing integration, negative-control, package-identity, and canonical verification seams.

### Pinned core source (CITED; confidence limited to the exact pin)

- [Nesturbator `include/nesturbator.h` at `2338608ab184f040620a30d17756f5e06a42d4e3`](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h) — native state ownership, included cartridge RAM, and loader refusal contract.
- [Nesturbator `src/state.c` at the same commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c) — pinned implementation evidence for validate-before-apply and battery media restore. The phase must still prove the actual LibFuturo public path.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — directly read CMake configuration and probed local tool versions.
- Architecture: HIGH — directly read current adapter, contract, public API, and process/package harnesses.
- Pitfalls: HIGH — grounded in accepted requirements and existing failure/oracle controls.
- Pinned native behavior: MEDIUM — exact upstream source is cited, but only consumer evidence can establish the integrated route.

**Research date:** 2026-11-07  
**Valid until:** 2026-12-07 for repository seams; re-check pinned package/artifact identity whenever the accepted target changes.
