# Phase 11: In-Process Snapshot Capture and Restore - Research

**Researched:** 2026-11-05  
**Domain:** C API, emulator machine-state serialization, installed-consumer validation  
**Confidence:** HIGH for pinned core and existing project seams; MEDIUM for proposed LibFuturo envelope/API details

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Restore continuation state
- **D-01:** Restore the native machine and the LibFuturo adapter state needed for coherent continuation through future public calls. This includes pending logical buttons and cumulative frame/tick history and validity, plus any other adapter bookkeeping that changes future observable behavior. These values rewind to the captured point. Transient audio/video buffers remain caller-owned outputs; host telemetry and physical input devices remain host-owned.
- **D-02:** A rejected restore preserves the full active instance behavior, including native machine state and LibFuturo bookkeeping. A successful restore commits adapter state only after the native core accepts the payload. Hosts that need monotonic telemetry across restore maintain it separately from guest progress.

### Public snapshot API and buffers
- **D-03:** Keep profile/configuration capability discovery through the existing capability query. The selected Nesturbator route reports support for this milestone's accepted scope; synthetic, Muhtari, and other unqualified routes remain unsupported.
- **D-04:** After loading eligible content, let the host query the exact bounded snapshot extent for that instance, then capture into caller-owned storage and restore from caller-owned bytes. Keep size discovery distinct from a short-buffer error. Capture rechecks capacity in case the instance was reloaded after the query; insufficient capacity leaves the destination and machine unchanged. The host must query again after a successful content load.
- **D-05:** Snapshot byte spans are opaque, remain host-owned, and are not retained by LibFuturo. Capture and restore do not advance guest execution. They are serialized with all other calls on the instance.

### Identity and refusal
- **D-06:** Use a small versioned LibFuturo envelope around the opaque native state. Bind it to the selected profile/configuration, exact core build and state format, and the same live instance's successful-load session. Check envelope identity, lengths, and bounds before calling the native restore; update adapter bookkeeping only after native restore succeeds.
- **D-07:** Do not add a cryptographic digest dependency for this ephemeral same-instance scope. The successful-load session binding associates the snapshot with the currently loaded content, and the pinned core validates its native state identity and checksum. This is not an authentication or sandbox boundary and makes no cross-instance or portability claim. The API and docs must not imply protection against a caller deliberately rewriting its own in-memory snapshot.
- **D-08:** Keep the existing accepted qualification limits: exact Nesturbator pin 2338608ab184f040620a30d17756f5e06a42d4e3, profile nesturbator-ntsc-v1, configuration nesturbator-default, and generated battery-free NROM fixture. Preserve the independent literal frame/tick and audio/video oracle, corrupted/truncated/identity-mismatch refusals, and source plus relocated installed-consumer proof from the roadmap.

### the agent's Discretion

- Choose function names and declarations, private envelope layout, and the internal per-instance/load-session token mechanism without broadening the accepted compatibility promise.
- Inventory adapter fields and map each status to explicit postconditions in the shared contract and Nesturbator profile. Keep all validation before mutation and keep rejected output/state behavior defined.
- Reuse the existing consumer relocation and evidence machinery. Add no production dependency unless implementation evidence shows a concrete need; any copied helper still needs provenance, tests, and an update owner.

### Deferred Ideas (OUT OF SCOPE)

- Durable snapshot files, process-restart recovery, crash/power-loss guarantees, and host storage policy.
- Battery-backed snapshot restore, its persistent-media generation effects, and expansion of media copy/import semantics.
- Cross-build, cross-version, cross-core, cross-platform, or different-instance compatibility.
- Additional profiles/cores, browser or hardware qualification, rewind, rollback, replay products, and netplay.
- Stable API/ABI, publication, release qualification, or changes to the independent v1.3 release gate.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| SNAP-01 | A host can query snapshot capability before use; the selected Nesturbator profile reports support for this milestone's accepted scope, while profiles without qualified support remain unsupported. | Existing capability query and explicit unsupported dispatches; add selected-route support and keep unqualified adapters unsupported. |
| SNAP-02 | A host can determine the bounded storage required and capture a machine snapshot at a defined API-call boundary into caller-owned storage without advancing guest execution. | Pinned native exact-size/save APIs; adapter-level size and capture calls; canary, short-capacity, and no-progress checks. |
| SNAP-03 | A host can restore a valid captured snapshot into the same live instance; replaying the same input and work sequence reproduces the independent literal frame/tick progress and video/audio outputs. | Existing generated NROM fixture, literal video oracle, real adapter consumer, and relocated package route. |
| SNAP-04 | A snapshot is bound to the selected profile/configuration, exact core build and state format, and loaded content; malformed, truncated, or mismatched snapshots are rejected before mutation, leaving the active machine unchanged. | Versioned envelope plus successful-load session identity; pinned native loader validates native identity/checksum transactionally; test every refusal followed by continuation comparison. |
| SNAP-05 | The public contract describes the accepted snapshot identity and same-process compatibility limits, and distinguishes machine state from battery-backed media and host-managed durable storage. | Update public header, shared contract, and selected Nesturbator profile together; explicitly exclude portability and battery-backed restore. |
</phase_requirements>

## Project Constraints (from AGENTS.md)

- Keep one canonical machine implementation per core and keep adapters thin; this phase must preserve the in-process trusted-core model. `[VERIFIED: AGENTS.md]`
- Specify ownership, guest time, lifetimes, errors, limits, and side effects. Keep durable game saves, machine snapshots, and host-managed durable revisions distinct. `[VERIFIED: AGENTS.md]`
- Keep core semantics independent of device APIs, UI frameworks, account services, and application configuration. Native in-process use is not a sandbox; compilation to Wasm/WASI does not qualify browser behavior. `[VERIFIED: AGENTS.md]`
- Preserve the exact pinned Nesturbator source and generated/licensed fixture; do not broaden support claims or change other repositories. `[VERIFIED: AGENTS.md; cmake/NesturbatorProbe.cmake:3-5]`
- Public acceptance must work from this checkout and declared public dependencies; verify source behavior and the installed consumer boundary, including failure and boundary cases. `[VERIFIED: AGENTS.md; docs/bootstrap/verification.md:5-26]`
- Do not add dependencies without concrete benefit; keep diagnostics and fixtures free of private data and protected ROM/BIOS content. `[VERIFIED: AGENTS.md]`
- Canonical local verification is `./scripts/check.sh`; the workflow config enables Nyquist validation and security enforcement. `[VERIFIED: .planning/config.json:21-52]`

## Summary

The native pinned Nesturbator API already offers exact-size, caller-buffer save/load operations. Its state is the whole machine at a frame boundary and its loader validates before applying; the missing piece is LibFuturo’s adapter state, which holds pending input, cumulative progress, halt state, and session flags outside the native payload. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L580; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L1-L18] [VERIFIED: src/nesturbator_adapter.c:26-43]`

The native loader checks the loaded cartridge’s mapper, submapper, region, ROM CRC-32, exact state length, state-format version, checksum, and serialized machine fields before apply. Its header records behavior revision but says the loader does not enforce it, so the wrapper must bind the exact LibFuturo core build and state-format identity as D-06 requires. CRC-32 is not authentication. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L81-L101; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L574] [VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-06/D-07]`

Implement the phase as three layers: profile/config capability reporting; bounded size/capture/restore operations in the public API and Nesturbator adapter; and source plus relocated installed consumers that prove replay and refusal behavior. Keep the native payload opaque to consumers. Put a small versioned LibFuturo envelope in front of it, carrying the accepted profile/config/build/state-format identity and a per-instance successful-load epoch. Validate envelope identity and all lengths before native restore, stage the adapter fields, call the native all-or-nothing loader, then commit the staged adapter fields only on success. This session epoch is an invalidation mechanism, not authentication. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L761; ASSUMED]`

The test fixture is battery-free, and that limit matters: the native state includes PRG/CHR RAM, including battery RAM where present, and restore may change the core’s save-generation count. The pinned core exposes a save-RAM span query; on a loaded cartridge without a span it returns a null pointer and zero extent, so use the no-span result as the eligibility gate for this milestone and reject exposed battery spans. Document that snapshot bytes are not persistent saves and make no portability or durability promise. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L516-L535; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L755-L758; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L575-L613] [VERIFIED: src/nesturbator_adapter.c:442-463; .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-08]`

**Primary recommendation:** Extend the public capability and API through the existing dispatch/adapter boundary, test a dedicated source consumer and the existing relocated installed-consumer harness, and keep `./scripts/check.sh` as the full phase gate. Do not add a production package. `[VERIFIED: include/libfuturo/libfuturo.h:190-206; src/synthetic.c:292-330; scripts/check.sh; .planning/config.json:42]`

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Snapshot capability discovery | API / Backend | — | `lf_get_capability` resolves selected profile/config support; this is not browser or device state. `[VERIFIED: include/libfuturo/libfuturo.h:190-195]` |
| Machine capture/restore | API / Backend | Database / Storage (in-process memory only) | The adapter invokes the native core, stores caller bytes only for the call, and does not own persistent storage. `[VERIFIED: docs/bootstrap/architecture.md:39-40,53; .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-04/D-05] [CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L569]` |
| Snapshot buffer ownership | API / Backend | Browser / Client or host process | The caller allocates and retains snapshot bytes; LibFuturo borrows them for a serialized call. `[VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-04/D-05] [CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L569]` |
| Replay and qualification | API / Backend | — | A C consumer drives the public API and compares machine progress and A/V outputs against independent expectations. `[VERIFIED: tests/nesturbator_session.c:84-95; docs/bootstrap/verification.md:7-16]` |
| Installed artifact identity | API / Backend | — | The downstream consumer resolves only the relocated installed CMake package and records artifact identity. `[VERIFIED: tests/installed-consumer/CMakeLists.txt:238-270; tests/installed-consumer/relocate-consumer.sh:31-70,300-350]` |

## Standard Stack

### Core

| Library / tool | Version | Purpose | Why standard |
|----------------|---------|---------|--------------|
| C | C17 | Public API, adapter and native consumer | Root CMake requires C17 and disables extensions. `[VERIFIED: CMakeLists.txt:1-7]` |
| CMake / CTest | Minimum project CMake 3.25; host probe CMake/CTest 4.4.3 | Configure, build, and register required source/consumer checks | Existing project route builds and checks required target/test inventories. `[VERIFIED: CMakeLists.txt:1-8,28-33; environment probe 2026-11-05]` |
| Nesturbator | Exact source pin `2338608ab184f040620a30d17756f5e06a42d4e3` | Native machine state implementation | Accepted project pin and the public native state API are already present. The pin is quoted in `cmake/NesturbatorProbe.cmake:3-5` and `.planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-08`. |

The root source declarations are `cmake_minimum_required(VERSION 3.25)`, `set(CMAKE_C_STANDARD 17)`, `set(CMAKE_C_STANDARD_REQUIRED ON)`, and `set(CMAKE_C_EXTENSIONS OFF)`. `[VERIFIED: CMakeLists.txt:1-7]`

The in-repo source-of-truth lines are `set(_nesturbator_commit "2338608ab184f040620a30d17756f5e06a42d4e3")` and `set(_nesturbator_repository "https://github.com/szTheory/nesturbator.git")`. The selected adapter identifies `static const char k_profile_id[] = "nesturbator-ntsc-v1";` and `static const char k_configuration_id[] = "nesturbator-default";`. `[VERIFIED: cmake/NesturbatorProbe.cmake:3-5; src/nesturbator_adapter.c:20-24]`

### Supporting

| Tool | Purpose | When to use |
|------|---------|-------------|
| AddressSanitizer and UndefinedBehaviorSanitizer | Detect memory and arithmetic faults in source test targets | Existing CMake applies sanitizer flags to owned test targets; retain for snapshot buffer bounds. `[VERIFIED: CMakeLists.txt:585-610]` |
| Installed CMake package `libfuturo::libfuturo` | Downstream public-header/link/runtime check | Relocated consumer must build against the moved install prefix only. `[VERIFIED: tests/installed-consumer/CMakeLists.txt:238-270; tests/installed-consumer/relocate-consumer.sh:467-495]` |

No new external dependency or package installation is needed. The package-legitimacy gate therefore has no package to audit. `[VERIFIED: 11-CONTEXT.md D-07 and the-agent's Discretion; docs/bootstrap/architecture.md:55]`

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|------------|-----------|----------|
| Small per-instance envelope and native state payload | Copy native bytes alone | Native bytes do not contain LibFuturo pending buttons or cumulative/validity bookkeeping, and do not bind this API to its accepted profile/config/build/load session. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L13-L18] [VERIFIED: src/nesturbator_adapter.c:26-43; .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-06]` |
| Caller-owned bounded storage | LibFuturo-managed state allocation or file API | Adds retained allocation/lifetime or durable storage policy outside D-04/D-05 and deferred scope. `[VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-04/D-05, Deferred Ideas]` |
| Same-live-instance successful-load session binding | Cross-instance/content hash portability | Broadens compatibility/security claims; explicitly deferred and no cryptographic digest dependency is accepted. `[VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-06/D-07, Deferred Ideas]` |

## Architecture Patterns

### System Architecture Diagram

```text
Host consumer
  | query capability / exact required extent
  | caller-owned buffer, serialized API call
  v
Public LibFuturo API
  | validate handle, route, loaded content, capacity and envelope bounds
  +--> unsupported adapters return unsupported
  v
Nesturbator adapter
  | capture: native state payload, then envelope metadata
  | restore: validate envelope -> native transactional load -> commit adapter fields
  v
Pinned Nesturbator instance
  | validates native identity, size, checksum and machine fields before APPLY
  v
Caller-owned snapshot bytes
```

`lf_get_capability` is the existing profile/config query; the public header currently declares it and `LF_CAP_SNAPSHOT` but no snapshot operation. The central capability dispatch currently returns unsupported for the selected Nesturbator and synthetic profile routes, and the Muhtari branch explicitly returns unsupported. Keep support selected-route only. `[VERIFIED: include/libfuturo/libfuturo.h:23-32,190-195; src/synthetic.c:270-330; docs/nesturbator-profile.md:185-190]`

The current query accepts only a null configuration for the Nesturbator route: `if (configuration_id != NULL) { return LF_UNSUPPORTED; }` at capability dispatch; the route’s effective configuration is `nesturbator-default`. Keep null as the capability query form for the sole default route, report snapshot support for that route, and do not broaden this query to unqualified configuration strings. `[VERIFIED: src/synthetic.c:314-330; src/nesturbator_adapter.c:20-24; docs/nesturbator-profile.md:24-30]`

### Recommended Project Structure

```text
include/libfuturo/libfuturo.h          # public capability/API contract
src/synthetic.c                        # dispatch plus explicit unsupported routes
src/nesturbator_adapter.c              # envelope, eligibility, capture/restore
tests/nesturbator_session.c             # existing required source consumer extended with snapshot checks
tests/installed-consumer/              # proposed public installed consumer coverage
docs/contract.md                       # shared normative ownership/errors/identity
docs/nesturbator-profile.md            # selected profile limits and postconditions
cmake/CheckContract.cmake              # declaration/docs/test traceability
cmake/ValidateRequiredResults.cmake    # required relocated evidence and controls
scripts/check.sh                       # canonical full gate
```

Reuse the existing required `nesturbator_session` consumer/target for snapshot source coverage. The root CMake helper registers each required test/target and timeout, and the required-result manifest is assembled at configure time; extend those registrations and contract traceability checks for the additional snapshot assertions. `[VERIFIED: CMakeLists.txt:22-33,363-372,572-588; cmake/CheckContract.cmake:22-80] [DECIDED: Phase 11 plan revision]`

### Pattern 1: Capability is route support; operation checks loaded eligibility

**What:** Keep capability reporting at profile/config level as decided. Once a machine is loaded, size/capture/restore must also check content eligibility and loaded state. Keep unqualified routes unsupported. `[VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-03/D-04; src/synthetic.c:303-330]`

**When to use:** Snapshot API entry points.

**Example (conceptual call sequence; proposed API names intentionally omitted):**

```text
query selected profile/config capability
load accepted battery-free content
query exact required byte extent
allocate caller buffer; capture without guest work
advance a fixed input/work sequence and save independent outputs
restore into that same live instance
replay the same sequence; compare literal progress and A/V output
```

Current status values quote: `LF_OK = 0`, `LF_INVALID_ARGUMENT = 1`, `LF_UNSUPPORTED = 2`, `LF_LIMIT_EXCEEDED = 3`, `LF_BUFFER_TOO_SMALL = 4`, `LF_RESOURCE_EXHAUSTED = 5`; capability value: `LF_CAP_SNAPSHOT = 6`. Map new API outcomes to these exact existing values and document the postcondition for each. `[VERIFIED: include/libfuturo/libfuturo.h:14-32]`

### Pattern 2: Validate, native commit, adapter commit

**What:** Before native restore, check envelope version/identity, overflow-safe total length, bounded payload size, and the session epoch. Parse adapter fields into temporary locals. Only call native restore after preflight; only after its success, copy staged adapter fields to live state. The pinned native loader performs all validation before its `APPLY` stage and documents all-or-nothing refusal. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L574-L580; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L574] [VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-02/D-06]`

**When to use:** Every restore, including corrupt, truncated, stale-session, or identity-mismatch input.

**Example (pseudocode):**

```text
parse and validate wrapper without changing instance
stage pending input, progress, tick validity, and halt/session flags
if any wrapper check fails: return with native and adapter state untouched
call pinned native load with exactly the payload extent
if native load refuses: return with adapter state untouched
commit staged adapter continuation fields
```

The live adapter fields require different restore treatment. Rewind `pending_buttons`, `cumulative_frames`, `cumulative_ticks`, `ticks_valid`, `halted`, and `positive_advance_started`; the last controls whether media import is still allowed. Keep `loaded`, `content_size_bytes`, and the current load-session token tied to this live load; validate the token but never restore it from the snapshot. Keep `media_generation_base` and allocator/core/output resources live; the accepted battery-free scope avoids native battery-generation changes. The native video/audio scratch buffers and palette are live/derived resources, and returned A/V remains caller-owned. `[VERIFIED: src/nesturbator_adapter.c:26-43,248-287,503-532; .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-01/D-02/D-05/D-06]`

### Pattern 3: Size/capture/capacity postconditions

**What:** Return an exact extent for eligible loaded content. Check envelope addition for overflow and recheck capacity at capture time. Short capacity returns the existing buffer-too-small result without touching caller bytes or machine state. Capture must not invoke guest work. Write the wrapper only after native save has succeeded, or otherwise stage output so any reported failure leaves caller memory unchanged. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L563-L572] [VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-04/D-05; include/libfuturo/libfuturo.h:14-20]`

**When to use:** Public query and capture operations and their short-buffer tests.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Core machine serialization | A second serializer, raw struct dumps, or copies of internal core fields | Pinned `nesturbator_state_size`, `nesturbator_save_state`, and `nesturbator_load_state` | Native implementation owns field ordering, validation, RAM, checksum, and atomic apply. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L580]` |
| Caller-storage ownership | A new LibFuturo allocator/retention API | Caller-owned buffers borrowed only for each call | Avoids cross-runtime allocator ownership and retained spans. `[VERIFIED: 11-CONTEXT.md D-04/D-05]` |
| Durable snapshot/recovery layer | File format, storage queue, restart recovery, battery save synchronization | No persistence API in this phase | Those recovery and durability promises are explicitly deferred. `[VERIFIED: 11-CONTEXT.md Deferred Ideas; docs/bootstrap/architecture.md:39,53]` |
| Integrity/authentication | A cryptographic digest for trusted same-process caller memory | Native core checksum plus session/route binding for this limited scope | User decision rejects a crypto dependency and says this is not authentication; checksums detect corruption but not deliberate rewriting. `[VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-07] [CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L580]` |

**Key insight:** Native machine bytes are not a complete LibFuturo continuation. The adapter separately holds pending input and progress metadata, so the wrapper must restore both layers coherently. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L13-L18] [VERIFIED: src/nesturbator_adapter.c:26-43]`

## Common Pitfalls

### Pitfall 1: Native success with stale adapter history

**What goes wrong:** The native machine rewinds, but next public result reports later cumulative frames/ticks or samples the wrong pending buttons.

**Why it happens:** The native state excludes host-set `bus.input_pending`; the adapter tracks pending buttons and frame/tick history separately. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L13-L18] [VERIFIED: src/nesturbator_adapter.c:34-43]`

**How to avoid:** Include all continuation-relevant adapter fields; replay fixed calls and compare literal progress plus A/V, not just native restore status.

**Warning signs:** First post-restore output looks correct but cumulative tick/frame values, later input sampling, or halt behavior differ.

### Pitfall 2: Refusal is not actually atomic across both layers

**What goes wrong:** Wrapper rejection mutates bookkeeping, native rejection changes live state, or a later bookkeeping validation fails after native commit.

**Why it happens:** A transactional native loader cannot roll back mutations made by LibFuturo before/after the call.

**How to avoid:** Finish all wrapper and staged-adapter validation first. Use the native all-or-nothing load. Keep post-success adapter commit infallible. For each malformed/truncated/identity mismatch, continue from the active pre-call state and check literal progress and A/V.

### Pitfall 3: Short capture scribbles past caller storage

**What goes wrong:** Header bytes or native bytes are written before capacity is rejected, or wrapper-plus-payload size arithmetic overflows.

**Why it happens:** A native exact-size routine does not account for the LibFuturo envelope, and capture occurs after a prior size query that may be stale following reload.

**How to avoid:** Recompute exact required size at capture; checked-add envelope and native extents; reject before writes; canary every byte outside the declared buffer; verify no guest progress occurred.

### Pitfall 4: Battery state is mistaken for a disposable machine cache

**What goes wrong:** Restore rewinds persistent save RAM or changes save-generation behavior even though the public API presents snapshots as in-memory continuation state.

**Why it happens:** Native serialization includes all PRG RAM and the loader increments save generation if restored save bytes differ. The native header declares `enum nesturbator_memory { NESTURBATOR_MEMORY_SAVE_RAM = 0 };`; its query distinguishes a loaded cartridge with no save span (`NULL`, `0`) from one with a writable battery span. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L516-L541; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L755-L758; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L575-L613]`

**How to avoid:** Keep this phase scoped to eligible battery-free content; make loaded-content eligibility explicit and reject unsupported battery-backed cases. Do not describe this state as a save file or durability acknowledgment.

### Pitfall 5: Source success is mistaken for installed-consumer evidence

**What goes wrong:** Tests pass with source include paths or a build-tree archive while installed exports, linking or relocation are broken.

**Why it happens:** The source consumer and package consumer exercise different build paths.

**How to avoid:** Add snapshot consumer coverage to the relocation stage, which moves the staged prefix before package discovery, and record child result markers plus the actual installed archive/executable identities. Existing script already records source/dependency and artifact identities for its child load-refusal route. `[VERIFIED: relocate-consumer.sh:31-70,300-350; cmake/ValidateRequiredResults.cmake:84-129]`

## Code Examples

### Native operations the adapter should call

The exact pinned header declares:

```c
size_t nesturbator_state_size(const nesturbator *inst);
nesturbator_status nesturbator_save_state(const nesturbator *inst, void *buf, size_t capacity);
nesturbator_status nesturbator_load_state(nesturbator *inst, const void *buf, size_t size);
```

`state_size` is an exact size query and returns zero for null/unloaded instances; save writes only on success and does not change the instance; load requires exact size and refuses atomically. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L563-L580; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L759-L761]`

The format macros at this pin are `#define NESTURBATOR_BEHAVIOUR_REVISION 9` and `#define NESTURBATOR_STATE_FORMAT_VERSION 3`. Bind the envelope to the native state-format version, not only to a behavior revision: the header states that behavior revision is recorded but load does not enforce it, while state-format revision governs byte layout. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L81-L101]`

### Proposed public API shape

Names below are a recommendation, not existing declarations; the maintainer’s discretion leaves names and signatures open. `[ASSUMED]`

```c
/* Proposed only: use size_t for exact byte extent and caller-owned spans. */
lf_status lf_snapshot_size(lf_instance *instance, size_t *required_bytes);
lf_status lf_snapshot_capture(lf_instance *instance, uint8_t *destination,
                              size_t capacity_bytes);
lf_status lf_snapshot_restore(lf_instance *instance, const uint8_t *source,
                              size_t extent_bytes);
```

Keep all returned bytes opaque to consumers. Public documentation should say who allocates/retains them, validity lifetime, serialized call requirement, exact size query timing, short-capacity effects, eligible loaded content, failure atomicity, identity scope, and non-portability. Existing status values are quoted in Pattern 1. `[VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-04-D-07; docs/contract.md:48-53,99-118]`

## State of the Art

| Old approach | Current approach | When changed | Impact |
|--------------|------------------|--------------|--------|
| No public snapshot operation; selected profile reports `LF_UNSUPPORTED` | Phase 11 plans an in-process opaque wrapper around pinned native state for one live loaded instance | Current phase | Add only the accepted route and preserve unsupported results for unqualified routes. `[VERIFIED: docs/nesturbator-profile.md:185-190; .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-03/D-06]` |
| Generic security templates sometimes use old ASVS category labels | Current OWASP ASVS is version 5.0.0; V2 is “Validation and Business Logic” | ASVS 5.0.0 publication listed 2025-05-30 | Use current labels; this local memory-buffer API mainly needs rigorous validation/bounds, not web authentication or sessions. `[CITED: https://asvs.owasp.org/; https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md]` |

**Deprecated/outdated:** Do not copy stale ASVS 4 numbering (where V2 meant Authentication) into this review; cite ASVS 5.0.0’s current category labels. `[CITED: https://asvs.owasp.org/; https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md]`

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The public API should expose three operations (size, capture, restore) and proposed names/signatures are suitable. | Proposed public API shape | Contract or naming constraints may require another shape; adapt before locking declarations. |
| A2 | A private per-instance `uint64_t` successful-load epoch invalidates prior session snapshots for the same-instance scope. | Summary; Pattern 2 | Resolved for Phase 11: initialize to zero; increment only after successful native content load; failed loads do not advance it; at `UINT64_MAX`, fail before native load with `LF_LIMIT_EXCEEDED` and preserve the active machine and adapter fields. A private/test-only boundary assertion verifies exhaustion without public ABI. |
| A3 | A dedicated source target named `nesturbator_snapshot` is the clearest focused harness seam. | Recommended Project Structure; Validation Architecture | Resolved: extend the tracked required `nesturbator_session` target for the source snapshot checks; the focused command remains specific to that existing target. `[DECIDED: Phase 11 plan revision]` |
| A4 | Adding an optional `--snapshot` relocation mode is worthwhile for fast installed-consumer iteration. | Validation Architecture | Resolved against a new mode: extend the existing `--save-restart` relocated stage/consumer to exercise snapshot and save proof once, keeping one canonical stage and report path. |
| A5 | The available macOS arm64 CMake/CTest and SDK toolchain is sufficient for implementing this phase’s current local qualification route. | Environment Availability | Does not imply qualification on other architectures, operating systems, browser, or hardware. |

## Resolved Planning Questions

1. **Per-instance load-session token:** Use a private `uint64_t` successful-load epoch initialized to zero. Increment only after the native loader successfully accepts new content; failed loads leave the epoch unchanged. If the current epoch is `UINT64_MAX`, return `LF_LIMIT_EXCEEDED` before calling the native loader and preserve the currently loaded machine and all adapter fields. Add a private/test-only boundary check for exhaustion without a public ABI change. This gives successful reload invalidation without wraparound or token reuse. `[DECIDED: Phase 11 plan revision; aligns with CONTEXT.md D-04/D-06 and the successful-load-only identity rule]`
2. **Relocated installed-consumer route:** Extend the existing `--save-restart` relocation stage and consumer to run snapshot and save proof once. Keep the single canonical stage in `./scripts/check.sh`; do not add a separate `--snapshot` route or report branch. `[DECIDED: Phase 11 plan revision; aligns with CONTEXT.md D-08 and reuse-the-existing-machinery discretion]`

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS arm64 / Apple Clang | Canonical source and relocation route | ✓ | Darwin 25.6.0 arm64; Apple Clang 21.0.0.101 | No other target is qualified by this phase. `[VERIFIED: environment probe 2026-11-05]` |
| CMake / CTest | Configure, build, focused and complete checks | ✓ | 4.4.3 / 4.4.3 | None needed on this host. `[VERIFIED: environment probe 2026-11-05]` |
| Xcode SDK via `xcrun` | `scripts/check.sh` platform preflight | ✓ | SDK 26.5 | Canonical script fails early if absent. `[VERIFIED: environment probe 2026-11-05; scripts/check.sh:8-35]` |
| Exact Nesturbator source checkout | Native state calls | ✓ | `2338608ab184f040620a30d17756f5e06a42d4e3`, clean at probe time | CMake pin fetches/verifies source if absent. `[VERIFIED: cmake/NesturbatorProbe.cmake:3-5; environment probe 2026-11-05]` |

**Missing dependencies with no fallback:** None observed for the current macOS arm64 route. This environment check does not qualify other hosts or system configurations.

## Validation Architecture

`nyquist_validation` is enabled, and the configured project test command is `./scripts/check.sh`. The canonical command requires the macOS arm64 Apple toolchain, configures the instrumented test core and optional Muhtari route, verifies required target/test manifests, runs CTest, and invokes the relocated consumer. `[VERIFIED: .planning/config.json:21-52; scripts/check.sh:8-35,184-202,220-359,430-455]`

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest 4.4.3 on the current host; C17 consumer tests |
| Config file | Root `CMakeLists.txt` and `tests/installed-consumer/CMakeLists.txt` |
| Quick run command | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'` `[DECIDED: Phase 11 plan revision; existing required consumer]` |
| Installed-consumer check | Extend the existing `--save-restart` relocated stage/consumer to run snapshot and save proof once; `./scripts/check.sh` remains the canonical route. `[DECIDED: Phase 11 plan revision]` |
| Full suite command | `./scripts/check.sh` `[VERIFIED: .planning/config.json:42]` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test type | Automated command | File exists? |
|--------|----------|-----------|-------------------|--------------|
| SNAP-01 | Selected Nesturbator route reports support; synthetic and Muhtari stay unsupported. | Unit/API | Focused snapshot test target plus existing capability coverage in CTest. | New assertions required; current unsupported branches exist. `[VERIFIED: src/synthetic.c:292-330]` |
| SNAP-02 | Exact extent; capture uses caller span; short capacity preserves canaries and progress; unloaded and generated battery-backed cases refuse without changing outputs or machine state; query/capture do not advance guest. | Public source consumer / adapter boundary | Focused required `nesturbator_session` CTest | Snapshot checks extend the existing required source consumer. `[VERIFIED: CMakeLists.txt:28-33,363-372; DECIDED: Phase 11 plan revision]` |
| SNAP-03 | Capture, advance fixed sequence, restore same instance, replay; independent literal frames/ticks and A/V match; wrong oracle is detected. | Source consumer + installed consumer | Focused CTest and relocated package consumer; full `./scripts/check.sh`. | Existing literal RGB oracle and wrong-expected-video control are in source consumer; add snapshot path. `[VERIFIED: tests/nesturbator_session.c:84-95,2886-2888]` |
| SNAP-04 | Malformed, truncated, wrong profile/config/build/format/content/session snapshot refused before native restore; a valid envelope with corrupted native payload reaches native restore and is rejected without changing native or adapter continuation; load-epoch exhaustion fails before native content load. | Boundary + negative controls | Focused `nesturbator_session` CTest and relocated consumer; full canonical command. | Native transactional restore exists; wrapper and public proof are new. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L574-L580; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L574]` |
| SNAP-05 | Public header, normative contract and selected profile agree on identity, ownership, refusal, same-instance limit, and persistent media separation. | Contract/docs traceability | Existing contract check during configure/full gate. | Extend `cmake/CheckContract.cmake` with snapshot declaration/doc/assertion markers. `[VERIFIED: cmake/CheckContract.cmake:22-80]` |

### Sampling Rate

- **Per implementation task:** Run the focused `nesturbator_session` CTest after building its existing target.
- **Installed package task:** Run the snapshot consumer through the moved-prefix route; inspect report marker and archive/executable hashes.
- **Phase gate:** Run `./scripts/check.sh` after the final change; it should include all new required tests and relocation proof.

### Wave 0 Gaps

- [ ] Implement and register a source-level snapshot consumer/test with literal replay and refusal continuation checks.
- [ ] Add capability, buffer canary, no-progress, content eligibility, malformed/truncated/mismatch and stale-load cases.
- [ ] Add public installed-consumer snapshot calls using only `libfuturo::libfuturo`; include it in relocated package validation.
- [ ] Update required target/test/result manifests, contract traceability, and result-parser negative controls for missing marker, failed child, or missing/mismatched artifact identity.
- [ ] Update public declarations, shared contract, and selected profile as part of implementation; connect normative clauses to executable assertions.

### Focused Harness and Evidence Seams

- The root `add_required_consumer_test` helper adds a CTest timeout and records both test and build target; keep new source coverage on this path. `[VERIFIED: CMakeLists.txt:22-33]`
- The current source test registration is `add_required_consumer_test(nesturbator_session nesturbator_session)`. Use this required-test/target pattern for the new source snapshot test. `[VERIFIED: CMakeLists.txt:363-372]`
- `scripts/check.sh` compares CTest and target inventories to required manifests and then runs the suite. Add snapshot rows consistently or the canonical gate will reject inventory drift. `[VERIFIED: scripts/check.sh:220-359; CMakeLists.txt:572-588]`
- The existing relocation script stages and moves the install prefix, copies consumer source into scratch, disables ambient package paths, configures/builds from the moved package, then checks child CTest. Reuse this stage; do not count a build-tree-linked binary as installed evidence. `[VERIFIED: relocate-consumer.sh:300-350,460-555; tests/installed-consumer/CMakeLists.txt:238-270]`
- Extend the required-result evidence checker so a missing snapshot marker, nonzero/skipped child, or absent installed archive/executable identity cannot be reported as passing. Add positive and negative control inputs to `cmake/ValidateRequiredResults.cmake`. `[VERIFIED: cmake/ValidateRequiredResults.cmake:4-46,73-129]`
- Keep the wrong-expectation control independent: current RGB values were fixed before the generated cartridge was run, and an existing mode deliberately substitutes a wrong expected value. Add analogous snapshot continuation control rather than deriving expectations from the adapter’s output. `[VERIFIED: tests/nesturbator_session.c:84-95,2886-2888]`
- Full relocation already runs from `./scripts/check.sh`; avoid paying for two stage/install cycles in the canonical gate. A dedicated focus mode is optional for development only. `[VERIFIED: scripts/check.sh:430-455; ASSUMED]`

No phase acceptance tests were run during this research. Environment probes and source inspections establish available tooling and test seams only; all implementation behavior above remains a planned test until verified. `[VERIFIED: research session 2026-11-05]`

## Security Domain

Security enforcement is enabled at ASVS level 1. This phase’s primary security surface is untrusted-looking caller bytes entering a public native API: checked lengths, overflow-safe envelope parsing, content/build/session matching, and failure atomicity. A same-process snapshot is not an auth token or sandbox. `[VERIFIED: .planning/config.json:50-52; 11-CONTEXT.md D-07]`

### Applicable ASVS Categories

| ASVS category | Applies | Standard control |
|---------------|---------|------------------|
| V2 Validation and Business Logic | Yes | Validate allowlisted format/version, identity, exact extent, arithmetic bounds, and adapter-field invariants before native mutation. Current ASVS 5.0.0 uses this label and covers input validation/business logic. `[CITED: https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md]` |
| V5 File Handling | No direct file API | Snapshot bytes are caller-owned memory spans; durable files are deferred. If a later file API is added, reassess this category. `[CITED: https://github.com/OWASP/ASVS/tree/v5.0.0/5.0/en; VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md Deferred Ideas]` |
| V6 Authentication / V7 Session Management / V8 Authorization | No | The private load epoch binds ephemeral bytes to an instance session; it is not user authentication or an access-control credential. `[CITED: https://github.com/OWASP/ASVS/tree/v5.0.0/5.0/en; VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-06/D-07]` |
| V11 Cryptography | No cryptographic function | No digest dependency is accepted. Native CRC-32 detects accidental state corruption; it is not a MAC or protection from deliberate rewriting. `[CITED: https://github.com/OWASP/ASVS/tree/v5.0.0/5.0/en; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L567-L580] [VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-07]` |

### Known Threat Patterns for the C API

| Pattern | STRIDE | Standard mitigation |
|---------|--------|---------------------|
| Envelope size addition or payload extent overflow | Tampering / Denial of Service | Checked addition and explicit maximum/bounds before reading or writing; reject before native call. `[VERIFIED: docs/bootstrap/architecture.md:55]` |
| Truncated/corrupt wrapper or mismatched native state | Tampering | Validate envelope first, then rely on pinned native identity/format/checksum validation; test refusal leaves continuation intact. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L574-L580; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L574]` |
| Snapshot from a different load session or route | Spoofing / Tampering | Compare wrapper profile/config/build/format/session binding before restore. Do not claim resistance to caller rewriting its own memory. `[VERIFIED: .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-06/D-07]` |
| Treating the native core or bytes as isolated | Elevation of Privilege / Information Disclosure | Keep trusted-core in-process boundary explicit; no claim of sandbox, authentication, confidentiality, or portability. `[VERIFIED: AGENTS.md; .planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md D-07]` |

## Sources

### Primary (HIGH confidence)

- `include/libfuturo/libfuturo.h` — current public capability/status/API boundaries.
- `src/nesturbator_adapter.c`, `src/synthetic.c` — current adapter fields, load lifecycle, and unsupported route behavior.
- Pinned Nesturbator public header and state implementation at commit `2338608ab184f040620a30d17756f5e06a42d4e3` — state size/save/load contract and validation-before-apply implementation. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L761; https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L613]`
- `.planning/workstreams/machine-state/phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md`, `REQUIREMENTS.md`, `ROADMAP.md` — accepted choices, requirements and scope.
- `docs/research/upstream-2026-10-31/09-nesturbator-integration.md` — existing accepted-pin integration audit.
- `CMakeLists.txt`, `scripts/check.sh`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`, `cmake/CheckContract.cmake`, `cmake/ValidateRequiredResults.cmake` — current test registration, installed consumer and evidence machinery.
- `docs/bootstrap/architecture.md`, `docs/bootstrap/verification.md`, `.planning/WORKFLOW.md` — project architecture and validation rules.

### Secondary (MEDIUM confidence)

- [OWASP ASVS 5.0.0 overview](https://asvs.owasp.org/) — current stable version and publication date.
- [OWASP ASVS 5.0.0 V2](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md) — current validation/business-logic category.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — C17, CMake, CTest, and pinned native dependency are in current source/build configuration.
- Architecture: HIGH for existing responsibilities and native state contract; MEDIUM for proposed public API and wrapper design because Phase 11 has not implemented it.
- Pitfalls: HIGH — adapter state inventory, native excluded state, and native load semantics are read from the exact pinned source and current project code.
- Validation: HIGH for existing seams and canonical route; MEDIUM for planned target names and focused relocation command, which are proposals.

**Research date:** 2026-11-05  
**Valid until:** 2026-12-05 for current project structure; recheck pinned dependency and ASVS version if the phase slips beyond that date.
