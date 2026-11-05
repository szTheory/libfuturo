<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Qualified route and restore boundary
- **D-01:** Keep the exact Phase 12 source/profile/configuration/fixture/target boundary above. The source and relocated installed consumers are both required; core-side capability or a source-only test does not qualify LibFuturo.
- **D-02:** Keep capture and restore in one live process, instance, and successful-load session. Do not imply snapshot file durability, restart restore, cross-instance restore, portability, or crash containment.
- **D-03:** Successful restore must restore machine continuation and battery RAM together. A rejected restore preserves native and adapter continuation state, the complete battery span and generation, and the host's acknowledged save record.

#### Media generation
- **D-04:** Keep shared API semantics general: `guest_generation` is core media-change information, not a host save revision or durability acknowledgment. Hosts copy and validate media bytes; they do not infer durable commit state from the generation number.
- **D-05:** In the exact qualified Nesturbator profile/build, a successful restore that changes battery bytes increments the reported generation by exactly one; a restore with identical battery bytes does not increment it. The pinned native state excludes `save_generation` from snapshot bytes and increments the live counter after applying changed battery RAM. The adapter's per-load delta remains the reported value. Do not promise this exact delta as a cross-profile or future-build rule.

#### Host save revision recovery
- **D-06:** Reuse the existing single-selected-save-path and host-acknowledgment model. Preserve the previous file and acknowledgment through the controlled partial staging-write failure before rename. After a successful replacement, verify that the selected/reopened save contains the restored bytes and is distinct from the prior payload. Do not add a revision-ID scheme, save-history format, or multi-writer policy for this phase.
- **D-07:** Keep guest generation, restored battery bytes, and host durable revision/acknowledgment as separate facts. Use the existing host save transaction seam; do not treat the core counter as a revision identifier.

#### Refusal and qualification evidence
- **D-08:** Exercise malformed, truncated, and incompatible battery-backed snapshots. After refusal, compare literal continuation, full battery bytes, generation, and the exact host acknowledgment with their pre-call values.
- **D-09:** Include an envelope-valid snapshot from a same-size alternate MMC1 fixture with different content identity and distinguishable battery bytes as a useful negative control. It should be refused without changing the active state or host save record.
- **D-10:** Use project-generated content and independent literal progress, video, audio, and complete media expectations. Run the public consumer workflow from source and through relocated installed artifacts using the canonical `./scripts/check.sh` route. Wrong-oracle, identity-mismatch, and missing/failed required evidence must fail qualification.

### the agent's Discretion
- Choose the fixture's exact instruction sequence and battery byte values, private test controls, and result-row names while preserving the accepted literal outcomes and identity binding.
- Reuse existing snapshot, save-staging, acknowledgment, and relocation helpers where they preserve the required consumer boundary. Keep new dependencies out unless concrete implementation evidence establishes a need; no new dependency is indicated by current research.
- The API/contract wording and profile-specific wording may differ in precision: shared language remains general, while the exact `+1` effect is stated only for the selected Nesturbator route.

### Deferred Ideas (OUT OF SCOPE)
- Fresh-process, different-instance, or different-load-session snapshot restore; durable snapshot files; crash/power-loss and post-commit recovery guarantees.
- Other battery layouts, profiles, cores, platforms, browser or hardware qualification, multi-writer save policy, rewind, rollback, or netplay.
- Revision-history/version-ID policy beyond the existing selected save path.
- Muhtari API 8 requalification, stable ABI/state format, software release/publication, hosted CI, hardware runs, sibling-repository operations, and the separate blocked v1.3 gameplay gate.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| SNAP-06 | A LibFuturo consumer can discover snapshot support and capture or restore the selected released Nesturbator profile with battery-backed MMC1 content, within the same process, live instance, and successful-load session. | Extend the existing public capability and snapshot route in `src/synthetic.c` and `src/nesturbator_adapter.c`; prove from both consumers. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:16`] |
| SNAP-07 | After a successful restore, the guest's battery RAM and machine state match the captured state, and fixed replay produces the independent literal progress, video, and audio expectations. | Reuse the generated MMC1 fixture and snapshot replay harness; add independent battery-route A/V/progress literals. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:17`] |
| SNAP-08 | A malformed, truncated, or incompatible battery-backed snapshot is refused before mutation; the active machine, battery media, and host's last acknowledged save revision remain unchanged. | Extend refusal-preservation helpers to check continuation, full media bytes/generation, and selected save/ack state. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:18`] |
| SAVE-07 | When snapshot restore changes battery RAM, a LibFuturo consumer can observe the changed media generation and copy the restored battery bytes through the public media API. | Check `lf_copy_media` before/after restore: exact span, identity, bytes, and generation delta. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:22`] |
| SAVE-08 | A host can commit restored battery bytes as a distinct durable save revision, while the previously acknowledged revision remains recoverable through restore and a failed replacement commit; after successful commit, the restored bytes are recoverable as the selected revision. | Reuse same-path staging, acknowledgment, failure-before-rename, and reopen helpers; assert old and new complete payloads. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:23`] |
| QUAL-01 | Source and relocated installed LibFuturo consumers prove the accepted behavior against release `v0.1.12` / commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, the generated battery-backed fixture, and identity-bound local macOS arm64 artifacts; mismatched identities and missing or failed required evidence do not qualify. | Extend CTest inventory, relocation report, required-result validation, and wrong-oracle/identity/missing-proof controls. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:27`] |
| DOC-01 | The public contract and Nesturbator profile state the battery-backed restore and media-generation effects, host save-revision obligations, and same-process/same-instance/same-session limit consistently. | Update public header, `docs/contract.md`, `docs/nesturbator-profile.md`, and their contract traceability check. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:28`] |
</phase_requirements>

# Phase 12: Battery-Backed Snapshot and Save Recovery — Research

**Researched:** 2026-11-05  
**Domain:** C17 core adapter, in-process machine snapshots, guest battery media, host-owned save transactions  
**Confidence:** HIGH for local adapter/test patterns; MEDIUM for pinned-core behavior (provided in accepted context and pinned source link); LOW for the yet-to-be-established battery-fixture A/V literals.

## Summary

Phase 12 extends the existing experimental Nesturbator snapshot route to the accepted MMC1 battery fixture while keeping the restore inside one process, live instance, and successful-load session. The exact route is Nesturbator release `v0.1.12`, source `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, effective configuration `nesturbator-default`, and local macOS arm64. Both the source consumer and separately linked relocated installed consumer are required. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:8`]

The core restores battery RAM as part of native machine state. The accepted pinned-source finding is that `save_generation` is excluded from the snapshot; restore compares the battery span before applying and increments the live counter once only when bytes change. The adapter reports a per-load delta through `guest_generation`. Keep that exact `+1` behavior profile-specific, and keep guest generation separate from the host's durable revision and acknowledgment. [CITED: `https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L13-L16`; `https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L573-L613`]

**Primary recommendation:** Add a dedicated battery snapshot/save-recovery journey to the existing source and relocation consumers. Reuse the public snapshot/media API and host save transaction helpers; preserve the previous acknowledgment on injected pre-rename failure; verify the later replacement by reopened full bytes; add no package, revision-ID scheme, or broader route. [VERIFIED: `12-CONTEXT.md:18-39,88-101`; `tests/nesturbator_session.c:2200-2367`]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Snapshot support, capture, restore and native validation | API / Backend | — | The adapter and selected core own machine continuation and restore validation; the public API exposes bounded caller-owned spans. [VERIFIED: `include/libfuturo/libfuturo.h:193-217`; `src/nesturbator_adapter.c:767-867`] |
| Battery media copy and guest generation | API / Backend | Client / Host | The adapter returns the live media bytes and core change token; the consumer copies those bytes. [VERIFIED: `include/libfuturo/libfuturo.h:233-243`; `src/nesturbator_adapter.c:890-925`] |
| Durable save path, replacement and acknowledgment | Database / Storage | Client / Host | The host transaction owns staging, rename, readback, and acknowledgment; core generation does not imply durable commit. [VERIFIED: `docs/contract.md:121-140`; `tests/nesturbator_session.c:2200-2367`] |
| Source/installed qualification and artifact identity | Client / Host | API / Backend | Separate public consumers exercise source and relocated artifacts; the route report binds outputs to those artifacts. [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:1049-1090`; `cmake/ValidateRequiredResults.cmake:649-708`] |

## Standard Stack

### Core

| Component | Version | Purpose | Why it is standard here |
|-----------|---------|---------|-------------------------|
| C | C17, required, extensions off | Adapter, fixtures, source and installed consumers | Project CMake contract. [VERIFIED: `CMakeLists.txt:1-8`] |
| CMake / CTest | CMake minimum 3.25; CTest registered by CMake | Build graph, focused tests, required result inventory | Existing project build/test path. [VERIFIED: `CMakeLists.txt:1-8,22-33`] |
| Nesturbator | `v0.1.12`, commit `2338608ab184f040620a30d17756f5e06a42d4e3` | Canonical selected NES machine/state implementation | Locked identity in the Phase 12 scope. [VERIFIED: `.planning/workstreams/machine-state/REQUIREMENTS.md:8`] |

### Supporting

| Component | Purpose | Use |
|-----------|---------|-----|
| `tests/nesturbator_save_fixture.h` + `tests/nesturbator_save_oracle.h` | Generated MMC1 fixture and independent whole-span media literals | Extend the existing source/installed harness; keep generated content out of tracked outputs. [VERIFIED: `docs/nesturbator-save-fixture.md:3-28,49-57`] |
| `cmake/ExpectNesturbatorSaveRestart.cmake` | Existing fixture generation, save commit, injected partial staging write and reopen route | Reuse transaction mechanics while adding the same-live-instance snapshot/recovery sequence. [VERIFIED: `cmake/ExpectNesturbatorSaveRestart.cmake:37-68,71-143`] |
| CTest and required-result validator | Required test registration and fail-closed identity/evidence checks | Add phase-specific rows and controls to the canonical inventories. [VERIFIED: `CMakeLists.txt:378-400,482-492,600-612`; `cmake/ValidateRequiredResults.cmake:649-708`] |

**Dependencies:** No new dependency is indicated. Keep the current exact core pin and project-owned fixture; package-manager legitimacy checks are not triggered by this phase. [VERIFIED: `12-CONTEXT.md:36-39`; `CMakeLists.txt:15-20,62-81`]

## Architecture Patterns

### System flow

```text
Generated MMC1 fixture
  -> source or relocated installed consumer
  -> discover snapshot capability; load; capture target state
  -> advance to distinct battery bytes; copy media; commit and acknowledge newer save
  -> restore captured state; copy restored media and compare generation/bytes
  -> injected partial staging-write failure before rename
       -> selected file and old host acknowledgment remain exact
  -> successful replacement at same selected path; reopen and verify restored bytes
  -> fixed replay checks literal progress, video, audio and media

Malformed / truncated / foreign-content snapshot
  -> preflight or native identity refusal
  -> compare continuation, entire battery span, generation and host acknowledgment
  -> all remain equal to the pre-call record
```

The diagram reflects the accepted Phase 12 observable sequence and refusal postconditions. Do not reinterpret it as restart snapshot restore or crash/power-loss testing. [VERIFIED: `.planning/workstreams/machine-state/ROADMAP.md:31-53`; `12-CONTEXT.md:18-34,115-121`]

### Recommended project structure

```text
src/nesturbator_adapter.c                 # battery-aware extent/preflight and restore bookkeeping
include/libfuturo/libfuturo.h             # shared capability/snapshot/media contract
docs/contract.md                          # general host/media/snapshot rules
docs/nesturbator-profile.md               # exact profile-specific battery generation effect
tests/nesturbator_session.c               # source public consumer journey
tests/installed-consumer/nesturbator_session.c # installed public consumer journey
tests/nesturbator_save_fixture.h          # generated MMC1 fixture
tests/nesturbator_save_oracle.h            # independent complete media literals
tests/installed-consumer/relocate-consumer.sh
cmake/ValidateRequiredResults.cmake        # identity and required-evidence gate
scripts/check.sh                           # canonical acceptance route
```

These files already contain the relevant seams; new test-row names and controls remain at planner discretion. [VERIFIED: `12-CONTEXT.md:62-78`; `src/nesturbator_adapter.c:665-867`; `CMakeLists.txt:364-400,482-492`]

### Pattern 1: Restore, then separately observe guest media

The host checks capability, queries the current exact extent after load, captures into caller-owned memory, advances to a different battery state, restores on the same instance, and copies media again. Compare the full expected media span and `guest_generation` independently; after a changed restore this exact pinned profile/build reports `+1`, while an identical-byte restore reports no increment. The API remains general: `guest_generation` is a core media-change token, never the host revision or commit receipt. [VERIFIED: `include/libfuturo/libfuturo.h:145-152,193-217,233-243`; `src/nesturbator_adapter.c:719-867,890-925`; D-04/D-05 above; pinned source link in Summary]

### Pattern 2: Acknowledge only after transaction success

Reuse `stage_save_envelope`, `commit_save_envelope`, `acknowledge_committed_save`, `save_acknowledgments_match`, and `read_save_envelope`. The injected failure writes a prefix to the same-directory temporary file and exits before rename; cleanup removes the stage and leaves the selected path/ack untouched. After a successful replacement, reopen the selected path and compare header and full payload bytes before updating the host acknowledgment. [VERIFIED: `tests/nesturbator_session.c:2200-2367`; `cmake/ExpectNesturbatorSaveRestart.cmake:105-143`]

### Pattern 3: Separate preflight and native identity refusal

Keep malformed envelope and truncated extent cases that stop before native load. Add an envelope-valid, same-size alternate MMC1 snapshot with different content identity and distinguishable battery bytes to reach native identity validation. Both routes must preserve the same subject continuation, complete battery media, generation, and host acknowledgment. The accepted pinned source context says the native loader checks identity and all state fields before its non-failing apply pass. [CITED: `https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L526-L613`; VERIFIED: `tests/nesturbator_session.c:2980-3193`; `12-CONTEXT.md:31-34,108-111`]

### Anti-patterns to avoid

- Do not enable snapshot capability for unrelated adapters or imply all battery layouts are qualified. Preserve the selected route and existing battery-free regression. [VERIFIED: `src/synthetic.c:270-338`; `src/nesturbator_adapter.c:665-696`; `12-CONTEXT.md:18-21,98-101`]
- Do not serialize `save_generation` as a restorable revision identity or make the shared contract promise the selected profile's exact `+1`. [VERIFIED: `12-CONTEXT.md:23-29`; `include/libfuturo/libfuturo.h:233-243`]
- Do not let a failed commit update the host acknowledgment; do not claim rename-based test evidence proves power-loss durability. [VERIFIED: `tests/nesturbator_session.c:2243-2266,2347-2367`; `12-CONTEXT.md:20,28-29,115-121`]
- Do not use output equality alone as the oracle. The saved-media oracle contains whole-span literals; add independent A/V and progress expectations for this battery fixture. [VERIFIED: `tests/nesturbator_save_oracle.h:8-39`; `tests/nesturbator_session.c:2149-2165`]

## Don't Hand-Roll

| Problem | Don't build | Use instead | Reason |
|---------|------------|-------------|--------|
| Native snapshot serialization/validation | A second Nesturbator state format or duplicate state parser | Pinned native save/load API through `src/nesturbator_adapter.c` | The core owns its state schema and validation; the adapter owns LibFuturo envelope/continuation checks. [CITED: pinned `state.c` link in Summary; VERIFIED: `src/nesturbator_adapter.c:767-867`] |
| Durable revision history | New revision IDs, history journal or multi-writer policy | Existing selected path, transaction helper and acknowledgment record | Explicitly out of scope; payload difference and reopen prove the new selected bytes. [VERIFIED: `12-CONTEXT.md:27-29,115-121`] |
| Save storage in core | Core file I/O or treating a generation as a commit | Existing host-owned stage/rename/readback/acknowledgment helpers | `lf_copy_media` returns caller-owned bytes; durability is host-owned. [VERIFIED: `docs/contract.md:121-140`; `tests/nesturbator_session.c:2200-2367`] |

## Common Pitfalls

1. **Generation mistaken for revision.** Restore can increment core generation independently of host file state. Capture the prior host acknowledgment, compare it after failed staging, then compare exact payload and acknowledgment only after successful readback. [VERIFIED: D-04–D-07; `src/nesturbator_adapter.c:913-925`; `tests/nesturbator_session.c:2347-2367`]
2. **Battery support broadens accidentally.** Current `get_snapshot_native_size` treats an available save span as unsupported, while the no-save route remains supported. Change the selected adapter path narrowly and preserve battery-free snapshot coverage; keep synthetic and Muhtari routes unsupported. [VERIFIED: `src/nesturbator_adapter.c:665-696`; `src/synthetic.c:303-332`]
3. **Negative control never reaches native identity checks.** A malformed header or wrong extent tests adapter preflight only. Use a valid same-size foreign-content snapshot for native identity refusal and keep this separate from malformed/truncated controls. [VERIFIED: `src/nesturbator_adapter.c:798-867`; `tests/nesturbator_session.c:3167-3193`; `12-CONTEXT.md:31-34`]
4. **Incomplete refusal vector.** Existing snapshot helper compares literal continuation for battery-free content; Phase 12 must also compare battery bytes/generation and the exact host acknowledgment after every relevant refusal. [VERIFIED: `tests/nesturbator_session.c:2980-3045`; D-08]
5. **Consumer evidence is incomplete.** A passing source CTest or core test alone does not qualify the installed package. Update required-test manifests, report fields, identity validator, expected markers, and negative controls in the same change. [VERIFIED: `CMakeLists.txt:600-612`; `scripts/check.sh:214-268,434-453`; `cmake/ValidateRequiredResults.cmake:649-708`]
6. **Overstating safety/durability.** The C API is not a memory-safety boundary; CRC/checksums are not authentication; same-session restore is not crash containment or power-loss recovery. [VERIFIED: `include/libfuturo/libfuturo.h:196-217`; `docs/nesturbator-profile.md:90-111,153-196`; `12-CONTEXT.md:20,115-121`]

## Code Examples

The public declarations quote the operations that the consumer should compose: “`lf_get_capability`”, “`lf_get_snapshot_size`”, “`lf_capture_snapshot`”, “`lf_restore_snapshot`”, and “`lf_copy_media`”. The public contract says the spans are caller-owned and operations on one instance are serialized. [VERIFIED: `include/libfuturo/libfuturo.h:193-243`; `docs/contract.md:142-190`]

```text
load exact MMC1 fixture into one instance
discover LF_CAP_SNAPSHOT and query exact snapshot extent
capture snapshot -> advance until battery bytes differ -> copy full media
commit newer bytes -> retain host acknowledgment
restore snapshot -> copy full media -> verify restored bytes and generation
attempt failed replacement -> verify old selected file and acknowledgment
commit restored bytes -> reopen selected file and verify exact payload
replay fixed input -> compare literal progress, video, audio, and media
```

This is a consumer-side order, not an API signature or a promise that the save path is crash-safe. For a refusal case, prepare an independent pre-call record of continuation/media/generation/acknowledgment and compare it after the refused restore. [VERIFIED: `12-CONTEXT.md:18-34`; `tests/nesturbator_session.c:2980-3045`; `tests/nesturbator_session.c:2200-2367`]

## State of the Art

| Existing state | Phase 12 target | Impact |
|----------------|-----------------|--------|
| Phase 11 snapshot qualification is battery-free and limited to one live instance/session. | Preserve that boundary and qualify one battery-backed MMC1 route with media-generation and host-recovery behavior. | Maintain battery-free regression coverage; no file-format or portability promise. [VERIFIED: `.planning/workstreams/machine-state/milestones/v1.4-phases/11-in-process-snapshot-capture-and-restore/11-VERIFICATION.md`; `12-CONTEXT.md:7-11`] |
| Save tests separately prove game-written bytes and failure-before-rename recovery. | Add a single public-consumer journey connecting snapshot restore to media copy and the same host transaction. | The current save helper is reusable, but the phase needs snapshot and save evidence in one causal journey. [VERIFIED: `cmake/ExpectNesturbatorSaveRestart.cmake:71-143`; `tests/nesturbator_session.c:2491-2613,2680-2777`] |

**Deprecated/outdated:** None identified for this phase. Existing battery-backed snapshot refusal is the current supported boundary until this phase implements and qualifies the accepted route. [VERIFIED: `docs/nesturbator-profile.md:153-196`; `src/nesturbator_adapter.c:665-696`]

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|-------|---------|---------------|
| — | No unverified implementation assumption is needed for the accepted route. Exact battery-fixture A/V literals remain an implementation/evidence task, not an assumed value. | — | The plan must not mark the fixture oracle complete until independent expected literals exist. |

## Open Questions — Resolved at Planning Level

Neither item requires a maintainer product decision: D-09/D-10 and the agent's-discretion section authorize the plan-owned implementation work below. Resolution assigns the derivation and validation; it does not claim the literal values or fixture outcomes have already been measured or verified.

1. **RESOLVED — Independent literal A/V and progress values:** `12-01-PLAN.md`, task 1, “Wire the battery restore and distinct-save commit through source and relocated public consumers,” owns the fixed capture/replay sequence and independent derivation of progress, complete active video, audio samples/count and full media literals in `tests/nesturbator_save_oracle.h`. Derive from the authored program, palette/APU reset behavior and pinned timing model; diagnostic observations may corroborate but cannot automatically populate expected values. Both consumers must assert those literals; `12-02-PLAN.md`, task 2, calibrates them with deliberate false expectations, and `12-03-PLAN.md`, task 2, documents their derivation. The values remain implementation outputs under D-10 and the agent's discretion. [VERIFIED: `12-CONTEXT.md:34-39`; `tests/nesturbator_save_oracle.h:8-39`; `tests/nesturbator_session.c:2149-2165`]
2. **RESOLVED — Alternate fixture mutation and frame sequence:** `12-02-PLAN.md`, task 2, “Reach native foreign-content refusal and prove the literal oracle rejects false expectations,” owns the same-size alternate MMC1 builder: guard the authored ADC immediate opcode/location, change its increment operand from one to two, and preserve mapper, PRG/CHR extents and battery layout. The task determines and checks its fixed guest-write/capture sequence, distinct full-media bytes/content identity, envelope validity and native identity refusal without mutation. Those outcomes remain unverified until implementation; the fixture choice is authorized under D-09/D-10 and the agent's discretion, while the positive fixture/digest and same-session support boundary stay unchanged. [VERIFIED: `12-CONTEXT.md:31-39`; `tests/nesturbator_session.c:3167-3193`]

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS arm64 + Apple toolchain | Required qualification target and `scripts/check.sh` | Yes | Darwin 25.6.0 arm64; Apple clang 21.0.0; `xcrun` 72 | None; other targets are out of scope. |
| CMake / CTest | Configure, build and local acceptance | Yes | CMake 4.4.3; CTest 4.4.3; project minimum CMake 3.25 | None needed on this host. |
| `shasum`, Git | Fixture/artifact digests and source identity | Yes | `shasum` available; Git 2.41.0 | None needed on this host. |
| Build tree | Existing local check path | Present | `build/check` | Canonical script configures/builds the selected checkout. |

Availability was probed in the research environment; no builds or tests were run. [VERIFIED: environment availability probe; `scripts/check.sh:8-33`]

## Validation Architecture

### Test framework

| Property | Value |
|----------|-------|
| Framework | C17 consumers, CMake and CTest. [VERIFIED: `CMakeLists.txt:1-8`] |
| Config | Root `CMakeLists.txt`; `build/check` is the canonical build directory. [VERIFIED: `scripts/check.sh:37-40`] |
| Focused build | `cmake --build build/check --target nesturbator_session` |
| Focused source checks | `ctest --test-dir build/check -R 'nesturbator_(snapshot|save)' --output-on-failure` |
| Full required route | `./scripts/check.sh` |

The canonical script already enforces Darwin/arm64, builds the source suite, runs required CTests, invokes the relocated installed consumer with `--save-restart`, and validates identity-bound reports. [VERIFIED: `scripts/check.sh:8-33,434-453,499-514`; `tests/installed-consumer/relocate-consumer.sh:1049-1090`]

### Requirements to test map

| Requirement | Behavior / boundary | Test type | Automated command | Existing coverage |
|-------------|--------------------|------------|-------------------|-------------------|
| SNAP-06 / SNAP-07 | Battery-backed capture/restore through public API; same instance/session; independent literal continuation, video, audio and media | Source + installed consumer | Focused CTest plus `./scripts/check.sh` | Existing snapshot consumer is battery-free; add battery route. [VERIFIED: `CMakeLists.txt:378-400`; `tests/installed-consumer/CMakeLists.txt:255-260`] |
| SNAP-08 | Malformed, truncated and incompatible battery snapshot refusal preserves continuation, full battery span, generation and acknowledgment | Source + installed consumer | Focused CTest plus canonical check | Existing refusal helper checks continuation; extend battery and host state vector. [VERIFIED: `tests/nesturbator_session.c:2980-3045`] |
| SAVE-07 | Changed restore yields expected generation delta and exact public media copy | Consumer assertion | Same battery snapshot CTest | Existing media API and fixture oracle exist; no restore-generation proof. [VERIFIED: `include/libfuturo/libfuturo.h:233-243`; `tests/nesturbator_save_oracle.h:8-39`] |
| SAVE-08 | Failed replacement preserves selected previous payload/ack; successful replacement reopens distinct restored payload | Host transaction integration | `./scripts/check.sh` | Save staging/ack helpers exist; connect them to same-session snapshot. [VERIFIED: `tests/nesturbator_session.c:2200-2367,2680-2777`] |
| QUAL-01 | Source and moved installed package route, exact pin/profile/config/fixture/target/artifact identity, missing/wrong evidence rejection | CTest + relocation/report controls | `./scripts/check.sh` | Extend required result/report inventory and validator controls. [VERIFIED: `scripts/check.sh:214-268,434-453`; `cmake/ValidateRequiredResults.cmake:649-708`] |
| DOC-01 | Shared/general and profile-specific contract aligned | Contract test + review | `./scripts/check.sh` | Header, contract and profile already have Phase 11 clauses; update traceability assertions. [VERIFIED: `include/libfuturo/libfuturo.h:196-217`; `docs/contract.md:142-202`; `docs/nesturbator-profile.md:153-196`] |

### Wave 0 gaps

- Add a dedicated battery-backed snapshot/recovery consumer path without replacing the existing battery-free snapshot regression.
- Extend source and relocated installed result markers/reports and the required-result validator for fixture, exact core/profile/configuration, target, child result, and installed LibFuturo/core/consumer digests.
- Add wrong-oracle, mismatched-identity, and missing/failed required-evidence controls; keep all these required in the canonical route.
- Add contract traceability assertions for battery-backed snapshot support, profile-only generation semantics, host acknowledgment, and the same-process/session limit.

These are planning gaps identified from the current CTest and relocation inventory; no Phase 12 checks have run. [VERIFIED: `CMakeLists.txt:378-400,482-492,600-612`; `cmake/ValidateRequiredResults.cmake:649-708`; `.planning/config.json:21-26`]

## Security Domain

Security enforcement is enabled at ASVS level 1 in project configuration. [VERIFIED: `.planning/config.json:50-52`]

### Applicable controls

| ASVS area | Applies | Phase control |
|-----------|---------|---------------|
| V2 Validation and Business Logic (ASVS 5.0.0) | Yes | Treat snapshot bytes as untrusted input; enforce bounds, identity, framing, native validation, and refusal-without-mutation. [CITED: `https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md`] |
| V5 File Handling (ASVS 5.0.0) | Yes, host test save path | Use controlled same-directory staging; validate exact file size/content and preserve the previous selected file on injected failure. [CITED: `https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x14-V5-File-Handling.md`; VERIFIED: `tests/nesturbator_session.c:2200-2262`] |
| V6 Authentication, V7 Session Management, V8 Authorization | No | This API has no account, credential, access-control or security-token session. Emulator load-session identity is a compatibility boundary, not user authentication. [CITED: `https://github.com/OWASP/ASVS/tree/v5.0.0/5.0/en`; VERIFIED: `include/libfuturo/libfuturo.h:196-217`] |
| V11 Cryptography | No cryptographic feature added | Do not describe CRC/checksum or fixture identity digest as authentication/integrity against an attacker. Snapshot is explicitly not an authentication boundary. [VERIFIED: `include/libfuturo/libfuturo.h:196-206`; `docs/nesturbator-profile.md:174-196`] |

### Known threat patterns

| Pattern | STRIDE | Mitigation |
|---------|--------|------------|
| Forged/truncated snapshot extents or content mismatch | Tampering / DoS | Bound and preflight the envelope before native load; test malformed, truncated, and valid-envelope foreign-content inputs. |
| Partial save staging write | Tampering / denial of service / data loss | Inject a bounded prefix-write failure before rename; preserve previous selected bytes and host acknowledgment; verify stage cleanup. |
| Core counter used as save revision | Tampering / repudiation of commit state | Keep media generation, payload bytes, and host acknowledgment separate; only acknowledge after readback. |

The in-process native core is trusted and can still affect its host; this proof does not add isolation or validate arbitrary invalid C pointers. [VERIFIED: `AGENTS.md:27-32`; `docs/nesturbator-profile.md:90-111`]

## Sources

### Primary local sources

- `12-CONTEXT.md` and machine-state `REQUIREMENTS.md` — locked scope, seven requirements, deferrals, exact pin, and success criteria.
- `STATE.md`, Phase 11 `11-CONTEXT.md`, `11-VERIFICATION.md` — current position and accepted snapshot baseline/consumer boundary.
- `include/libfuturo/libfuturo.h`, `docs/contract.md`, `docs/nesturbator-profile.md` — public API ownership, refusal, media and persistence rules.
- `src/nesturbator_adapter.c`, `src/synthetic.c` — existing support dispatch, battery-backed refusal, snapshot preflight and media generation.
- `tests/nesturbator_save_fixture.h`, `tests/nesturbator_save_oracle.h`, both Nesturbator consumer sources, `cmake/ExpectNesturbatorSaveRestart.cmake`, relocation script/CMake, `CMakeLists.txt`, `cmake/ValidateRequiredResults.cmake`, `scripts/check.sh` — fixture, transaction, evidence and canonical check patterns.

### Pinned source context

- [Pinned Nesturbator state format and exclusions](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L13-L16).
- [Pinned Nesturbator validation/apply and battery generation update](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L526-L613). Context-backed behavior only; this phase does not authorize operating in the Nesturbator repository.

### Security reference

- [OWASP ASVS 5.0.0 overview](https://asvs.owasp.org/); [V2 Validation and Business Logic](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md); [V5 File Handling](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x14-V5-File-Handling.md).

## Project Constraints (from AGENTS.md)

- Keep the exact Nesturbator pin/profile/configuration/fixture/target and source plus relocated installed consumer boundary; do not alter sibling repositories or their stops. [VERIFIED: `AGENTS.md:26-32`; `12-CONTEXT.md:18-39`]
- Keep selected cores linked in-process; do not claim sandboxing, crash isolation, snapshot durability, or portability. [VERIFIED: `AGENTS.md:29-31`; `12-CONTEXT.md:20,115-121`]
- Separate machine snapshots, guest persistent media, and host durable save revisions; state ownership, limits, errors and effects. [VERIFIED: `AGENTS.md:30-32`]
- Use generated/licensed fixtures; keep raw saves, commercial media, credentials and private data out of tracked files. [VERIFIED: `AGENTS.md:40-41`; `docs/nesturbator-save-fixture.md:49-57`]
- Keep dependencies flat; add none without concrete evidence. [VERIFIED: `AGENTS.md:32`; `12-CONTEXT.md:36-39`]
- Use the canonical local check route and fail closed on missing, failed, skipped, cancelled or identity-mismatched required proof. [VERIFIED: `AGENTS.md:37-39`; `scripts/check.sh:214-268,434-453`]

## Metadata

**Confidence breakdown:**
- Stack: HIGH — local CMake/C17/CTest declarations and tool versions were read/probed.
- Adapter/host patterns: HIGH — existing source and consumer helpers were opened directly.
- Pinned native behavior: MEDIUM — supplied accepted context and exact primary-source link; no upstream repository operation performed.
- Battery-route literal A/V: LOW — current save helper validates output availability but does not contain literal A/V expectations; Phase 12 must establish and review them.

**Research date:** 2026-11-05  
**Valid until:** 2026-12-05 for local code patterns; refresh source pins if the selected identity changes.
