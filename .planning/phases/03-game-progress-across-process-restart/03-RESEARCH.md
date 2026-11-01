# Phase 3: Game Progress Across Process Restart - Research

**Researched:** 2026-11-01
**Domain:** C API persistent media, real-core save span, host file commit and process-restart verification
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Persistent-media identity and import
- **D-01:** Add bounded public media import for compatible loaded media and keep copy-out as a stable host-owned copy. The Nesturbator adapter validates the media identity and exact byte extent before copying into its writable span. Import is allowed only after a successful content load and before the first positive guest advance. Rejection leaves live media unchanged. No mutable core pointer crosses the SDK boundary. — **Reversibility:** costly — changing the experimental source contract later would touch SDK declarations, adapters, examples, tests, and normative docs; no stable binary ABI is promised.
- **D-02:** Separate **media identity** from **loaded content identity**. Media metadata names the writable media kind/slot and exact extent. The host's save envelope binds those bytes to the content and effective configuration already held by the host. Do not treat Nesturbator's 32-bit ROM CRC as an exact content identity, add a content-hash dependency to the SDK, or promise cross-core/cross-version save compatibility in this phase.
- **D-03:** Expose the core's guest-change generation with copied bytes. For Nesturbator, host imports do not count as guest writes. Treat this generation as session-local change information, not a globally monotonic host revision or proof of durability. The host acknowledgment must refer to the generation and exact payload it committed; any future host-managed revision remains a separate concept.
- **D-04:** Reject wrong media identity, wrong extent, and over-limit or malformed save-envelope input before changing live media. Host validation of the saved content/configuration identity happens before calling the public import operation. No invalid import may partially overwrite the live save span.

### Host commit and failure boundary
- **D-05:** The reference host stages a complete save in a temporary file in the destination directory and treats same-filesystem rename as the commit point. A controlled partial staging-write failure is injected before rename; the old file and its prior acknowledgment remain unchanged and are restored by a fresh process. In-place overwrite does not meet this postcondition; a journal or two-generation store is unnecessary for this phase.
- **D-06:** Emit a successful acknowledgment only after the replacement reaches the tested commit point, and associate it with the captured guest generation and exact payload written. Do not acknowledge a dirty flag or serialization alone. The test establishes ordinary process-exit/relaunch recovery on the selected local profile; it does not claim recovery from an OS crash, sudden power loss, post-rename error, or damaged storage. A failure after rename can have an uncertain outcome and is outside this controlled failure case.

### Generated fixture and restart oracle
- **D-07:** Use a project-owned generated MMC1 battery-backed cartridge with a small authored program that changes battery-backed bytes. The current generated NROM is not a battery-save fixture. Do not use Nesturbator's non-installed upstream test helper, copy upstream fixture code, or track ROM/save binaries.
- **D-08:** Keep the fixture generator separate from literal expected save bytes and expected continuation. The first fresh process runs the generated guest and commits its copied media; a second process regenerates the same content, loads/imports the saved envelope before execution, then checks the independently expected continuation and bytes. Record the generator inputs, fixture identity/digest, rights, and notices.
- **D-09:** Exercise wrong media identity and size, import timing, stable-copy lifetime, guest generation changes, successful exact-payload acknowledgment, and the controlled pre-commit write failure through the public consumer and the existing `./scripts/check.sh` route. Keep tests deterministic and local; do not dispatch hosted CI or run upstream project workflows as part of this phase.

### the agent's Discretion
- Choose exact API record/function names and fields while preserving the decisions above and the existing `struct_size`, status, ownership, and bounded-buffer patterns.
- Choose the generated cartridge bytes/program, its literal continuation oracle, the small host envelope representation, temporary-file naming/cleanup, and exact controlled write-failure injection point before rename.
- Keep the SDK/runtime dependency surface flat. Prefer a small owned helper where it is understandable and maintainable; any copied code still needs provenance, license, tests, and an update owner.
- Keep the new save semantics aligned across the public declaration, focused specification/profile docs, generated fixture, public consumer, and required-result checks. Phase 4 owns the complete v1 specification/conformance/automation acceptance.

### Deferred Ideas (OUT OF SCOPE)
- Power-loss/OS-crash recovery, dual-generation files or journals, corruption recovery, multi-writer conflicts, cloud synchronization, and cross-core/cross-version save portability remain outside Phase 3.
- Machine snapshots and their restore guarantees remain separate and optional; this phase proves persistent game media only.
- The open CORE-03 broad parser-input gap is not folded into this save phase; it still needs an explicit bounded follow-up before milestone close.
</user_constraints>

<phase_requirements>
## Phase Requirements

Descriptions below are copied verbatim from `.planning/REQUIREMENTS.md:30-33,44`. [VERIFIED: `.planning/REQUIREMENTS.md:30-33,44`]

| ID | Description | Research Support |
|----|-------------|------------------|
| SAVE-01 | A host can obtain stable copies of game-written persistent media with the identity, geometry and change information needed to store the correct bytes for the loaded session. | Use the pinned public writable-span API and copy bytes plus its guest generation into caller-owned storage; verify identity, exact extent and stable-copy lifetime through the real public adapter. |
| SAVE-02 | A host can import compatible persistent bytes before the selected profile begins execution, rejecting wrong identity or size before changing the live save contents. | Validate the host envelope first, then validate media identity and exact length before obtaining/copying to the real writable span; cover invalid calls with unchanged-state controls, including a small successful synthetic load path. |
| SAVE-03 | A fresh host process can restore the first process's committed game-save bytes and observe expected continued progress through the real core and generated fixture. | Generate an owned MMC1 battery fixture and drive writer and restorer as distinct executable invocations, with literal expected saved bytes and continuation independent of the generator. |
| SAVE-04 | A host write failure preserves the previous committed save, and a successful save acknowledgment corresponds to the exact payload/generation written. | Stage a complete immutable snapshot beside the destination, inject a partial staging failure before rename, and acknowledge only after the rename commit point using the same captured payload and generation. |
| REAL-02 | An integrator can reproduce the real-core input/A/V/save proof using owned generated cartridge fixtures with recorded source, generation inputs, identity and applicable rights/notices. | Extend the current pinned real-core public consumer and canonical check route; record fixture generator inputs, exact identity/digest and ownership/notices without tracking generated ROM/save bytes. |
</phase_requirements>

## Summary

Phase 3 should extend the current bounded-copy C API with a symmetric bounded import operation, and implement the actual adapter against the exact pinned Nesturbator save span. The public boundary should pass only caller-owned bytes and media metadata; the adapter should fetch the source pointer for the duration of one call, verify identity and exact extent, copy, and discard the pointer. Nesturbator’s generation is a count of eligible guest bus writes, not a byte-difference signal or host revision. Its lifetime is the core instance, so the host should record it with a snapshot and never compare it across processes. [VERIFIED: `include/libfuturo/libfuturo.h:136-187`; `build/check/_deps/nesturbator-src/include/nesturbator.h:498-541`, pinned revision `2338608ab184f040620a30d17756f5e06a42d4e3`]

For durable host state in this phase, use the context’s narrow boundary: stage a complete bounded envelope in a unique temporary file in the destination directory, inject failure after a prefix write but before rename, and treat a successful same-filesystem rename as the tested commit point. The test should run a writer and then a restorer in separate processes, and repeat with failed staging to prove the old save still restores. This establishes ordinary local process-exit/relaunch behavior only; Apple’s filesystem documentation does not justify extending that claim to power loss or OS crash. [CITED: [Apple `rename(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/rename.2.html); phase limits copied from `03-CONTEXT.md` D-05–D-06]

The highest sequencing risk is the synthetic API boundary: the current synthetic `lf_load` rejects malformed input and returns `LF_UNSUPPORTED` for every well-formed load. Therefore it cannot exercise “successful load, then import before first advance” as written. Add a minimal bounded synthetic test-load state before claiming those invalid-import and timing cases are covered, or keep the synthetic tests to host-file failures and ensure the real Nesturbator consumer covers all media-import semantics. The former is the stronger recommendation because SAVE-02 explicitly calls for synthetic failure cases. [VERIFIED: `src/synthetic.c:354-372`; requirements at `.planning/REQUIREMENTS.md:30-31`]

A second contract point should be settled before adapter coding: the current Nesturbator profile sets `.media_extent_bytes = 0U,` [VERIFIED: `src/nesturbator_adapter.c:84-86`] while the Nesturbator media-copy dispatch currently returns `LF_UNSUPPORTED` [VERIFIED: `src/nesturbator_adapter.c:434-445`]. The pinned source reports a per-loaded save span whose size depends on cartridge header/mapper configuration, so do not infer that a zero profile value is the loaded span or hard-code the simple fixture’s 8 KiB as universal. Keep `lf_media_info.extent_bytes` as the exact loaded extent and explicitly decide whether the profile field means a maximum, a fixed extent, or “dynamic/not statically known.” [VERIFIED: pinned Nesturbator header `:502-524`]

**Primary recommendation:** Plan the API/adapter contract first, then implement a project-owned generated MMC1 battery fixture and independent oracle, then build a process driver and host commit helper, and finally wire every case into `./scripts/check.sh`. Keep SDK media semantics, host envelope/file handling, and the fixture generator in separate layers.

## Project Constraints (from AGENTS.md)

- Treat current user decisions and `.planning/PROJECT.md`, `REQUIREMENTS.md`, active `ROADMAP.md`, and `STATE.md` as authoritative; preserve authored guidance when generated summaries change. [VERIFIED: `AGENTS.md:7`]
- Read available context and `.planning/WORKFLOW.md` before planning; follow the invoked GSD workflow and avoid additional acknowledgment gates. [VERIFIED: `AGENTS.md:12-13`]
- Continue authorized work through appropriate implementation, tests and review, while preserving existing stops. This phase does not authorize another phase, public release, hosted CI or sibling-project operation. [VERIFIED: `AGENTS.md:14,18`; `03-CONTEXT.md` D-09]
- Close out with actual outcome, checks, limits, next actor and clear-to-clear status; name the exact next OpenGSD command. [VERIFIED: `AGENTS.md:15-17`]
- Maintain one canonical core implementation with thin adapters. Synthetic tests may aid development but cannot replace the actual real-core public-consumer acceptance. [VERIFIED: `AGENTS.md:26-27`]
- Keep the selected core linked in-process; do not describe error handling as crash isolation. Keep core semantics independent of UI, device APIs, account services and application configuration. [VERIFIED: `AGENTS.md:28-30`]
- Specify ownership, guest time, lifetimes, errors, limits and side effects. Keep persistent game saves separate from machine snapshots and host-managed durable revisions. [VERIFIED: `AGENTS.md:29`]
- Prefer a small flat dependency surface and explicit boundaries. Any copied helper needs provenance, license, and an owner for maintenance. [VERIFIED: `AGENTS.md:31`]
- Preserve the project roadmap lifecycle, refresh rolling and active roadmap views at relevant phase transitions and meaningful evidence, and never mark unrun work complete. [VERIFIED: `AGENTS.md:35`]
- Use repeatable checks at the shipped consumer boundary with happy/error/boundary coverage and meaningful negative controls; use the same canonical commands locally and in CI. [VERIFIED: `AGENTS.md:36`]
- Run current checks after the final change before claiming completion or committing; state exact scope and distinguish unrun, unsupported and failed checks. [VERIFIED: `AGENTS.md:37`]
- Keep declarations, docs, examples, tests and compatibility policy aligned. Test installed artifacts separately from source checks; gate releases on the exact validated identities. Phase 4 owns the broader installed-consumer acceptance. [VERIFIED: `AGENTS.md:38`; `03-CONTEXT.md` phase boundary]
- Ensure public builds/tests use this checkout and declared public dependencies; do not search unrelated local repositories or modify another project without authorization. [VERIFIED: `AGENTS.md:39`]
- Keep credentials, PII, raw saves, commercial ROM/BIOS bytes, protected SDKs and confidential records out of tracked files, logs and fixtures. Use generated/licensed content and verify rights/notices before applying licenses or copying third-party material. [VERIFIED: `AGENTS.md:40`]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Expose persistent media bytes, identity and guest generation | API / Backend | — | The public C API owns the bounded operation contract; the adapter maps core-owned spans into caller-owned copies. |
| Validate media compatibility and import before execution | API / Backend | Browser / Client — | SDK/adapter validates media kind and exact extent; host storage validates content/config identity and envelope before invoking it. |
| Serialize and commit save envelopes | API / Backend (reference host/test) | Database / Storage — | This phase’s small reference consumer owns persistence; the core and SDK do not own files. |
| Verify continuation after restart | API / Backend (consumer) | Database / Storage | Separate invocations prove persistence; literal expected bytes/progress remain independent of generator logic. |

## Standard Stack

### Core

| Library / tool | Version | Purpose | Why standard here |
|----------------|---------|---------|-------------------|
| C | C17; extensions disabled | Public SDK, adapters, reference consumer | This is the project’s existing native API language and build mode. The source says: `set(CMAKE_C_STANDARD 17)`, `set(CMAKE_C_STANDARD_REQUIRED ON)`, `set(CMAKE_C_EXTENSIONS OFF)`. [VERIFIED: `CMakeLists.txt:4-6`] |
| CMake + CTest | Minimum CMake 3.25; local probe 4.4.3 | Build pinned core, register required consumers and orchestrate process tests | Existing project manifests and check script already enforce required targets/tests. `cmake_minimum_required(VERSION 3.25)` and `include(CTest)` are present. [VERIFIED: `CMakeLists.txt:1-7`] |
| Nesturbator | Exact source commit `2338608ab184f040620a30d17756f5e06a42d4e3` | Real mapper-backed battery span and game continuation | The project pins source at a full Git commit and verifies it before exposing the target. Exact declarations: `set(_nesturbator_commit "2338608ab184f040620a30d17756f5e06a42d4e3")`, `set(_nesturbator_repository "https://github.com/szTheory/nesturbator.git")`, `GIT_TAG "${_nesturbator_commit}"`. [VERIFIED: `cmake/NesturbatorProbe.cmake:3-15`; [pinned public header](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h)] |

### Supporting

| Tool | Version | Purpose | When to use |
|------|---------|---------|-------------|
| CMake `cmake -E sha256sum` | CMake 3.25 project baseline | Record and verify generated fixture identity without an SDK hash dependency | Use on a runtime-emitted cartridge; `file(SHA256 ...)` is suitable only when the fixture exists at CMake configure time. Keep digest and generator inputs as recorded metadata. [CITED: [CMake 3.25 `file()`](https://cmake.org/cmake/help/v3.25/command/file.html), [CMake 3.25 CLI](https://cmake.org/cmake/help/v3.25/manual/cmake.1.html)] |
| Apple POSIX `rename(2)` | Selected macOS filesystem | Replace the prior committed save after a complete sibling temp file has been staged | Use only as the ordinary process commit point declared in D-05; do not infer crash/power-loss durability. [CITED: [Apple `rename(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/rename.2.html)] |

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|------------|-----------|----------|
| Same-directory temp plus rename | In-place overwrite | In-place writes can destroy the previous committed file after a partial write, violating SAVE-04 and D-05. [CITED: Apple `rename(2)`; `03-CONTEXT.md` D-05] |
| Same-directory temp plus rename | Journal or dual-generation storage | Stronger recovery mechanisms add format/state complexity not needed for the explicitly limited pre-rename failure and ordinary restart case. |
| Project-owned generated MMC1 battery cartridge | Existing generated NROM | Current generated NROM is not a battery-save fixture, so it cannot prove mapper-backed save import/export or game-written persistence. [VERIFIED: `03-CONTEXT.md` D-07] |
| Host content/config identity in envelope | Nesturbator ROM CRC as exact content identity | The upstream header exposes a 32-bit ROM CRC and it is not suitable as the host’s exact content/config identity; keep identity source in host-owned content metadata. [VERIFIED: `03-CONTEXT.md` D-02; pinned upstream header] |

**Installation:** None. This phase uses the already pinned CMake FetchContent source and project toolchain; it adds no package-manager dependency. The exact upstream project/license should remain attributed in project documentation as applicable.

## Package Legitimacy Audit

Not applicable: no new package-manager package is recommended or installed. The selected upstream library is already pinned by the project’s CMake source declaration; do not change that pin during this phase without a separately authorized requirement/roadmap update.

## Architecture Patterns

### System Architecture Diagram

```mermaid
flowchart LR
  subgraph P1[Writer process]
    G1[Generated MMC1 guest] --> C1[Nesturbator core]
    C1 --> A1[Thin libfuturo adapter]
    A1 --> S1[Bounded copied snapshot: bytes + media identity + generation]
    S1 --> H1[Host envelope and same-directory temp file]
    H1 -->|rename succeeds| F[(Committed save file)]
  end
  subgraph PF[Update process with injected staging failure]
    U[Advance from prior progress] --> S2[New copied snapshot]
    S2 --> H3[Stage replacement]
    H3 -->|prefix write fails before rename| X[Discard temp; keep prior file and acknowledgment]
  end
  subgraph P2[Fresh restorer process]
    G2[Regenerate identical guest] --> C2[Nesturbator core]
    F --> H2[Validate envelope: content/config + media identity + exact size]
    H2 -->|valid bytes before positive advance| A2[Bounded public import]
    A2 --> C2
    C2 --> O2[Independent expected continuation and save bytes]
  end
  X -->|old committed bytes remain| H2
```

ASCII view: `guest → core span → adapter copy → host snapshot → temp file → rename → save file → fresh process validation/import → continued guest → literal oracle`.

### Recommended Project Structure

Keep ownership in existing boundaries: extend `include/libfuturo/libfuturo.h` for public metadata/import and `src/nesturbator_adapter.c` for save-span mapping; add the smallest successful load state needed in `src/synthetic.c`; keep fixture generation and independent literals in the test/consumer area; keep file envelope, staging and process orchestration in the reference consumer/test layer; update CMake required-test registration, `scripts/check.sh`, and the focused Nesturbator/profile docs. These are existing integration points recorded in the phase context; host file I/O must not move into the SDK/core. [VERIFIED: `03-CONTEXT.md` Existing Code Insights; `include/libfuturo/libfuturo.h:173-187`; `CMakeLists.txt:90-113`; `scripts/check.sh:171-201`]

### Pattern 1: Copy and Import Without Leaking Core Pointers

**What:** The public copy/import calls should fill caller-owned bounded bytes/metadata and borrow input only until import returns. Run them only while guest execution is quiescent unless the API defines synchronization. The ownership behavior follows the accepted phase decisions. [VERIFIED: `03-CONTEXT.md` D-01/D-03/D-04] The quiescent, serialized call rule is an assumption pending an explicit API concurrency contract. [ASSUMED]

**When to use:** For media read/write across the SDK boundary; never return the writable span pointer.

**Recommended sequence:**

1. Require a successfully loaded compatible content session. For import, reject after any positive guest advance.
2. Validate request shape, media identity, exact extent, maximum bound, and host envelope identity before copying any byte.
3. Query the current source span through `nesturbator_get_memory` inside the adapter call; check non-null pointer and exact source extent against the accepted profile.
4. Copy bytes and the guest generation to host-owned output; keep the core pointer local to this call.
5. For import, copy only after all rejection checks pass. Verify rejected import preserves a prefilled live-span canary and does not change the guest generation.

The current public record is:

```c
typedef struct lf_media_info {
  size_t struct_size;
  const char *identity;
  size_t extent_bytes;
  uint64_t guest_generation;
} lf_media_info;
```

This quote is verbatim from the declaration; it has no import operation yet. The proposed API should follow the existing `struct_size`, caller-buffer, status, and bounded-buffer patterns. [VERIFIED: `include/libfuturo/libfuturo.h:136-141`, `173-187`]

Pinned upstream source explicitly documents the save span’s lifetime as ending on unload, a successful reload, or core destruction; its generation increments on eligible guest CPU writes, including writes that store the same byte, while host writes do not count. It is initialized with core creation and is not reset by cartridge load/unload, so treat it as source-instance-local and record it only as a captured session value. The upstream header declares `enum nesturbator_memory { NESTURBATOR_MEMORY_SAVE_RAM = 0 };`, `nesturbator_get_memory(...)`, and `nesturbator_save_generation(...)`. [VERIFIED: `build/check/_deps/nesturbator-src/include/nesturbator.h:498-541`, pinned at `2338608ab184f040620a30d17756f5e06a42d4e3`; [upstream header](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h)]

### Pattern 2: Immutable Snapshot to Exact Commit Acknowledgment

**What:** Capture bytes and generation into one immutable host-owned snapshot. Pass that snapshot unchanged to envelope serialization and commit. Create the success acknowledgment only after rename returns success, and populate it from that same snapshot. This directly prevents a later core write from changing what the acknowledgment claims was saved. [ASSUMED: recommended host implementation shape from D-03/D-05/D-06]

**Pseudocode:**

```text
snapshot = copy_media_into_owned_buffer(instance)
envelope = encode(content_id, effective_config_id,
                  snapshot.media_id, snapshot.extent,
                  snapshot.generation, snapshot.bytes)
write_all(temp_in_destination_directory, envelope)
close(temp)
rename(temp, committed_path)  # tested commit point
ack = { generation: snapshot.generation, payload: snapshot.bytes }
```

Use a versioned, length-bounded envelope with fixed byte order and explicit fields rather than dumping a C struct with padding. Require exact declared payload length, supported envelope version, correct content/config identity, media identity and media extent; reject truncation, over-limit size and trailing unexpected bytes before import. This is a recommended format shape; exact fields remain discretion under D-02/D-04. [ASSUMED: format details]

### Pattern 3: Two Process Invocations, One Independent Oracle

**What:** A test driver invokes a writer executable, checks the committed envelope and exact acknowledgment payload/generation, then invokes a fresh restorer executable with the same generated cartridge and save path. The restorer proves the guest read the imported bytes by observing a separately authored expected continuation and expected bytes. For the failure flow, first seed a valid committed save and retain its acknowledgment snapshot; invoke an update process that stages a different snapshot and fails after a prefix write but before rename; require no new acknowledgment and byte-for-byte equality with the previous committed envelope; then launch a fresh restorer and check the prior expected progress. [ASSUMED: test-driver arrangement using existing CMake pattern]

The repository already uses a CMake script to execute a real consumer in normal and deliberately-wrong-oracle modes. Reuse that process-driver approach and a unique scratch directory under the build tree rather than introducing another framework. The current wrapper is registered as `nesturbator_oracle_negative_control` at `CMakeLists.txt:106-113` and the canonical script requires the same name. [VERIFIED: `CMakeLists.txt:106-113`; `scripts/check.sh:171-181`]

### Anti-Patterns to Avoid

- Returning or retaining a mutable Nesturbator pointer beyond the adapter call; a successful reload invalidates it. [VERIFIED: pinned header `:498-541`]
- Treating generation as “bytes changed,” a host revision, or durable-storage proof; the upstream counter counts writes and host import does not increment it. [VERIFIED: pinned header `:498-541`]
- Validating only a short ROM CRC or checking the envelope after mutating live media; this can accept the wrong content or partially replace the save. [VERIFIED: phase decision D-02/D-04; upstream header CRC contract]
- Using the fixture generator to calculate its own expected save or continuation; identical generator/oracle bugs can pass. [VERIFIED: `docs/bootstrap/verification.md`; phase decision D-08]
- In-place overwrite, predictable shared temporary filename, or acknowledging before rename; each weakens the prior-file or exact-ack postcondition. [CITED: Apple `rename(2)`; phase decision D-05/D-06]
- Claiming `fsync` or ordinary process restart proves power-loss recovery. Apple documents that successful `fsync` can still leave data unwritten/reordered after OS crash or power failure; this phase explicitly defers that scope. [CITED: [Apple `fsync(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fsync.2.html), [Apple `fcntl(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fcntl.2.html)]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| SHA-256 fixture identity | A custom hash implementation | CMake `file(SHA256 ...)` or `cmake -E sha256sum` | CMake already exposes this utility at the project’s declared minimum; avoids a new runtime dependency and weak hand-rolled integrity code. [CITED: CMake docs above] |
| Save span lifetime | A separate ownership/pointer wrapper exposed to callers | Bounded adapter copy/import over the existing public core API | The source pointer is invalidated by defined lifecycle events; bounded copying keeps core ownership private. [VERIFIED: pinned header `:498-541`] |
| Host file transaction | Journal/dual-generation subsystem | Complete sibling temp file plus rename for the accepted pre-rename failure | More machinery is unnecessary for this scope and does not improve the chosen acceptance boundary. [ASSUMED: recommendation following D-05/D-06] |
| Content identity | A new SDK hashing dependency | Existing host-owned exact content/config identity carried in the envelope | The phase explicitly excludes an SDK hash dependency and rejects the core’s short ROM CRC as exact identity. [VERIFIED: `03-CONTEXT.md` D-02] |

**Key insight:** The durable-save correctness proof is a chain of ownership transitions: core-owned span → immutable host copy with source generation → bounded host envelope → staged file → renamed commit → fresh process import → independently expected guest continuation. Each transition needs its own check; a generation counter or serialized buffer alone is insufficient.

## Common Pitfalls

### Pitfall 1: Generation Appears Reset on Cartridge Reload

**What goes wrong:** The host mistakes a nonzero source counter after a content reload, or compares a fresh process’s counter numerically with the previous process.
**Why it happens:** Nesturbator’s counter belongs to the core instance and is not reset by cartridge load/unload.
**How to avoid:** Expose the raw session source counter alongside bytes; host compares it only within its current loaded session. A fresh process starts a new core instance; it validates content/save identity rather than comparing generations across processes.
**Warning signs:** “Dirty” is set by comparing generation with zero, or a persisted old generation is used as the new instance’s baseline. [VERIFIED: pinned header `:498-541`]

### Pitfall 2: Import Test Is Green Without a Successful Synthetic Load

**What goes wrong:** Synthetic tests pass only rejection paths and never test “after successful content load / before advance.”
**Why it happens:** `src/synthetic.c` currently returns unsupported for all well-formed loads.
**How to avoid:** Add one minimal bounded synthetic test content/load state, then cover too-early import, wrong ID/extent, unchanged media and import not incrementing guest generation; otherwise clearly limit synthetic checks to host-storage failures and cover adapter semantics in the real consumer. The minimal synthetic load is recommended to satisfy the explicit synthetic-case request.
**Warning signs:** Tests invoke `lf_import_media` only on a never-loaded instance. [VERIFIED: `src/synthetic.c:354-372`; `SAVE-02` in `.planning/REQUIREMENTS.md:30-31`]

### Pitfall 3: Generator and Oracle Share the Same Mistake

**What goes wrong:** A bad PRG image or mapper/header offset is accepted because the expected output is derived from the same generator.
**Why it happens:** One code path produces both test input and expected result.
**How to avoid:** Keep literal expected save bytes and continuation separate; include at least a boundary-sensitive check for the selected writable range. Upstream’s private test uses a generated MMC1 battery image and writes at `$6000` and `$7FFF`, which is useful precedent but must not be copied or treated as proof of the project adapter. [VERIFIED: pinned `tests/core/test_save.c:1-40,68-99,161-208`; [upstream test](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/tests/core/test_save.c)]

### Pitfall 4: Commit Is Confused with Durable Media Flush

**What goes wrong:** The implementation reports power-loss safety based on a successful `rename()` or `fsync()`.
**Why it happens:** Namespace replacement and stable-media ordering are different guarantees.
**How to avoid:** Name the tested boundary “ordinary process-exit/relaunch”; keep the controlled injected failure before rename. Treat any post-rename error as uncertain and leave crash/power-loss handling deferred. [CITED: Apple `rename(2)`, `fsync(2)`, `fcntl(2)`]

### Pitfall 5: Read and Write Span Geometry Do Not Match

**What goes wrong:** The adapter copies a prefix or wrong mapper window, leaving the end of a valid save unmapped.
**Why it happens:** The pinned header describes MMC1 span sizes that depend on the ROM header/PRG size; NES 2 exposes V/N sizes, and other mapper configurations have distinct layouts. A simple fixture may only exercise the default span.
**How to avoid:** Validate source pointer and reported extent against the loaded content’s actual span and document the profile-level `media_extent_bytes` semantics separately. Test first and last bytes through the public API and guest. Consider a banking/offset-sensitive fixture only if source inspection shows the selected board mapping could otherwise escape this phase’s contract. This remains a design point, not an established failure in the current project. [VERIFIED: pinned header `:502-524`; `src/nesturbator_adapter.c:84-86`; exact mapping still requires runtime verification]

## Code Examples

Verified declarations from the public SDK:

```c
typedef enum lf_status {
  LF_OK = 0,
  LF_INVALID_ARGUMENT = 1,
  LF_UNSUPPORTED = 2,
  LF_LIMIT_EXCEEDED = 3,
  LF_BUFFER_TOO_SMALL = 4,
  LF_RESOURCE_EXHAUSTED = 5
} lf_status;

typedef struct lf_media_info {
  size_t struct_size;
  const char *identity;
  size_t extent_bytes;
  uint64_t guest_generation;
} lf_media_info;
```

These values and fields are quoted verbatim; `lf_import_media` is a proposed addition and is not in the current header. Plan explicit status behavior for malformed input, wrong identity/extent, over-limit data, and unsupported media, preserving state on every rejected import. [VERIFIED: `include/libfuturo/libfuturo.h:13-20,136-141,173-187`]

The exact source pin is also present in CMake:

```cmake
set(_nesturbator_commit "2338608ab184f040620a30d17756f5e06a42d4e3")
set(_nesturbator_repository "https://github.com/szTheory/nesturbator.git")
FetchContent_Declare(nesturbator
  GIT_REPOSITORY "${_nesturbator_repository}"
  GIT_TAG "${_nesturbator_commit}"
```

[VERIFIED: `cmake/NesturbatorProbe.cmake:3-15`]

For a fixture generated during CMake configuration, the documented hash command is:

```cmake
file(SHA256 "${fixture_path}" fixture_sha256)
```

This is CMake documentation syntax, not a claim that a project fixture already exists. For a fixture emitted at test runtime, run the documented `cmake -E sha256sum <file>` command from the test driver instead. [CITED: [CMake 3.25 `file()`](https://cmake.org/cmake/help/v3.25/command/file.html), [CMake 3.25 CLI](https://cmake.org/cmake/help/v3.25/manual/cmake.1.html)]

## State of the Art

| Older/unsafe approach | Recommended approach here | Why it matters |
|-----------------------|---------------------------|----------------|
| Host receives a mutable core RAM pointer | Caller-owned bounded copy/import methods | Pointer validity ends at source lifecycle events; API keeps source lifetime private. [VERIFIED: pinned upstream header] |
| “Save dirty” means file is durable | Ack ties captured generation and exact bytes to rename success | Guest change and host persistence are distinct events. [VERIFIED: phase decisions D-03/D-06] |
| A successful `fsync` proves power-fail safety | Explicitly scoped ordinary restart proof; defer crash/power loss | Apple warns successful sync may not establish durable disk state after OS crash/power failure. [CITED: Apple `fsync(2)`] |
| Generated expected output is accepted as oracle | Separate literal continuation and save bytes | Prevents a shared fixture/oracle bug from passing. [VERIFIED: phase decision D-08; project verification guidance] |

**Deprecated/outdated:** Do not use the old ASVS v2/v3/v4 numbering for authentication/session/access-control categories. OWASP ASVS 5.0.0 reorganized these: validation/business logic is V2, file handling V5, authentication V6, session management V7, authorization V8, cryptography V11. [CITED: [OWASP ASVS 5.0.0 V2](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md), [V5](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x14-V5-File-Handling.md), [ASVS 5.0.0 source](https://github.com/OWASP/ASVS/releases/tag/v5.0.0)]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The adapter obtains the live span bytes and guest generation in one `lf_copy_media` operation; all per-instance operations are serialized, and guest state changes during advance, so no advance can occur between the paired reads. | Pattern 2 | Preserve serialized calls and assert generation/copy lifetime through the real consumer; this establishes only the host-visible pair and makes no concurrent-use guarantee. |
| A2 | A small authored MMC1 program can deterministically read, increment and persist a small progress value across two reset-started processes, and its exact continuation can be expressed as a few independent literals. | Pattern 3; Pitfall 3 | A mapper/program issue could expand the fixture work; validate the guest bytes with the pinned public adapter before building host file machinery around it. |
| A3 | For this selected fixture, the supported core span is fixed for one loaded content and can be represented by exact `extent_bytes`; no bank-switching API is needed to expose the host save span. | Pattern 1; Pitfall 5 | Incorrect geometry could silently truncate or mislabel media; derive the actual source span from the pinned public API at runtime and document profile behavior. |
| A4 | CMake’s built-in SHA-256 is sufficient for reproducible fixture identification; no security authenticity claim is required for the local save envelope. | Standard Stack | If envelopes later cross trust boundaries, identity checking alone is not authentication; that broader threat model is outside current scope. |

## Resolved Planning Questions

The planning review resolved all three formerly open implementation choices. These are accepted plan decisions, not runtime evidence; Phase 3 execution must still prove the observable behavior through the selected public consumer.

1. **Profile and loaded extent semantics — resolved.** Define `lf_profile.media_extent_bytes` as a static profile extent when fixed, with `0` explicitly meaning content-dependent/dynamic extent. `lf_media_info.extent_bytes` always reports the exact writable span for the successfully loaded content. Do not use the simple fixture's measured size as a profile-wide bound. The adapter validates the actual loaded span before copy/import. [Plan: `03-02-PLAN.md`, Task 2; CONTEXT D-02/D-04]

2. **Copy/generation coherence and serialization — resolved.** Implement `lf_copy_media` as one adapter operation that reads the pinned writable span and guest generation while all per-instance calls are serialized. Since guest mutation occurs during serialized advance, no advance can interleave between those reads. This is a host-visible paired snapshot under the documented serialized-call contract only; the API does not promise concurrent or cross-thread use. [Plan: `03-01-PLAN.md`, Task 1; CONTEXT D-01/D-03]

3. **Synthetic successful-load coverage — resolved.** Add one narrowly bounded, project-owned synthetic test content path so the public API can verify successful-load/pre-positive-advance import timing and unchanged-state rejection. Preserve malformed and unsupported failure cases; do not add a general synthetic content/media format. [Plan: `03-02-PLAN.md`, Task 1; CONTEXT D-01/D-04]

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS arm64 | Selected ordinary restart/file behavior profile | ✓ | macOS 26.6.2 [VERIFIED: `sw_vers -productVersion`, `uname -sm`] | None for the selected profile; this research does not establish other OS behavior. |
| C compiler | SDK, adapter, generated guest consumer | ✓ | Apple clang 21.0.0 (`clang-2100.1.1.101`) [VERIFIED: `clang --version`] | — |
| CMake / CTest | Existing project build and required process tests | ✓ | CMake 4.4.3 [VERIFIED: `cmake --version`]; project minimum is 3.25 [VERIFIED: `CMakeLists.txt:1`] | — |
| Pinned Nesturbator source | Real save-span adapter | Present in local build tree; read only | `2338608ab184f040620a30d17756f5e06a42d4e3` [VERIFIED: local `git rev-parse HEAD`; `cmake/NesturbatorProbe.cmake:3-15`] | Standard project FetchContent fetch from the pinned public repository. |

No test, build, upstream workflow, hosted CI dispatch or runtime save proof was run during this research. The environment probes and local source inspection establish availability/source facts only.

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CMake + CTest; project uses C17. [VERIFIED: `CMakeLists.txt:1-7`] |
| Config file | `CMakeLists.txt`; `include(CTest)` is present. [VERIFIED: `CMakeLists.txt:1-7`] |
| Quick run command | `./scripts/check.sh` — `.planning/config.json` states exactly: `"test_command": "./scripts/check.sh"`. [VERIFIED: `.planning/config.json:42`] |
| Full suite command | `./scripts/check.sh` — the canonical route builds required targets, checks required tests are discoverable, runs CTest, and checks result markers. [VERIFIED: `scripts/check.sh:171-269`] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test type | Automated command | File exists? |
|--------|----------|-----------|-------------------|--------------|
| SAVE-01 | Real loaded save bytes/identity/extent/generation copied to caller buffer; copied data stays stable after later calls/reload/destroy per documented lifetime | Public consumer integration | `./scripts/check.sh` | ❌ New coverage needed |
| SAVE-02 | Compatible bytes imported after successful load and before positive advance; wrong identity, extent, malformed and over-limit input rejected without modifying live bytes; host import does not count as guest write | Real adapter integration + synthetic boundary | `./scripts/check.sh` | ❌ New API and synthetic successful-load coverage needed |
| SAVE-03 | Writer and fresh restorer processes use generated battery MMC1 fixture; restorer observes independent expected continuation and exact persisted bytes | Process-level integration | `./scripts/check.sh` | ❌ New generator, literal oracle and process driver needed |
| SAVE-04 | Partial staging failure leaves prior committed bytes and prior acknowledgment; successful acknowledgment names exact committed bytes and captured generation | Host storage integration + fresh process | `./scripts/check.sh` | ❌ New storage helper and failure injection needed |
| REAL-02 | Fixture is reproducible from recorded source/inputs, identity/hash, rights and notices; canonical route emits required result marker | Reproducibility / CI gate | `./scripts/check.sh` | ❌ Wire new required tests and result marker |

The existing canonical required test names, copied verbatim from the script, are:

```text
synthetic_tracer
synthetic_session
synthetic_boundaries
oracle_negative_control
nesturbator_probe
nesturbator_session
nesturbator_load_failures
nesturbator_frame_failures
nesturbator_oracle_negative_control
```

Add the save-specific consumer(s) to the generated required-test manifest and this required-name list, then require explicit success markers. Current values are sourced from `scripts/check.sh:171-181`. The existing script discovers and executes required CTest tests, and checks pinned real-session markers at `:196-269`. [VERIFIED: `scripts/check.sh:171-269`]

### Sampling Rate

- **Per task commit:** Run a narrowly selected CTest during development; preserve exact command and result in the task summary.
- **Per wave merge:** Run the relevant consumer/failure tests through CTest.
- **Phase gate:** Run the canonical `./scripts/check.sh` after the final change; this phase must not dispatch hosted CI or upstream workflows.

### Wave 0 Gaps

- [ ] Add the public bounded import declaration and contract.
- [ ] Add minimal successful synthetic load state to test import timing and unchanged-state rejection.
- [ ] Add owned generated MMC1 battery fixture generator and literal independent save/continuation oracle.
- [ ] Add public real-core consumer checks for span extent, first/last bytes, copy lifetime, generation movement, import timing and refusal controls.
- [ ] Add host envelope validation, unique same-directory staging and controlled partial-write failure injection.
- [ ] Add a CMake process driver that invokes writer/restorer in fresh processes and verifies both normal and failed-stage paths.
- [ ] Register each new required test and marker in CMake and `scripts/check.sh`.
- [ ] Update focused API/profile/seam documentation with ownership, exact extent, generation scope, fixture provenance and restart limits.

## Security Domain

Security enforcement is enabled in project config (`"security_enforcement": true`, `"security_asvs_level": 1`). [VERIFIED: `.planning/config.json:50-51`]

### Applicable ASVS Categories

OWASP ASVS 5.0.0 is the current cited structure; the project does not claim ASVS compliance. [CITED: [OWASP ASVS 5.0.0 release](https://github.com/OWASP/ASVS/releases/tag/v5.0.0)]

| ASVS category | Applies | Standard control for this phase |
|---------------|---------|---------------------------------|
| V2 Validation and Business Logic | Yes | Parse bounded envelope lengths/version/identity before live import; reject malformed/truncated/trailing data and preserve old state. |
| V5 File Handling | Yes | Use an exclusive unique temp file in the destination directory, bounded writes, cleanup on pre-rename failure, and no predictable shared staging path. |
| V6 Authentication | No | Local generated test consumer has no user authentication. |
| V7 Session Management | No | No account/session service is added. |
| V8 Authorization | No | No multi-user or remote storage access is introduced. |
| V11 Cryptography | Limited / no security control | SHA-256 may identify generated fixture bytes; it must not be presented as envelope authentication or secrecy. |

### Known Threat Patterns for Native C Save Handling

| Pattern | STRIDE | Standard mitigation |
|---------|--------|---------------------|
| Truncated or oversized envelope length causes out-of-bounds access | Tampering | Parse using checked arithmetic, enforce maximum envelope/media extent, and compare exact file length before allocation/import. |
| Wrong content/media envelope overwrites a live save | Tampering | Validate host content/config identity and media identity/extent before any live-span write. |
| Partial save write destroys the last good file | Denial of service / Tampering | Stage a complete replacement and fail before rename; keep prior file intact. |
| Save bytes leak through logs or fixtures | Information disclosure | Keep raw bytes out of logs/tracked files; report only status, sizes and expected fixture digest. |
| Symlink/race on predictable temp filename | Tampering | Create a unique exclusive file in the destination directory with restrictive permissions; avoid reuse of attacker-controlled paths. |

## Sources

### Primary (HIGH confidence)

- `include/libfuturo/libfuturo.h` — current media record, bounded copy operation and status values.
- `cmake/NesturbatorProbe.cmake` — exact pinned Nesturbator source revision and target verification.
- `scripts/check.sh` and `CMakeLists.txt` — current required test route and process-driver precedent.
- [Nesturbator public header at pinned commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h) — save-span pointer validity and generation semantics; read from the exact local checkout at the pinned commit. Source inspection does not prove libfuturo runtime behavior.
- [Nesturbator upstream save test at pinned commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/tests/core/test_save.c) — source precedent for generated MMC1 battery fixture and span checks; it uses non-installed internals and is not suitable to copy or execute in this phase.

### Secondary (official documentation)

- [Apple `rename(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/rename.2.html) — same-filesystem replacement and rename error semantics.
- [Apple `fsync(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fsync.2.html) and [Apple `fcntl(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fcntl.2.html) — limits of claiming crash/power-loss durability.
- [CMake 3.25 `file()`](https://cmake.org/cmake/help/v3.25/command/file.html) and [CMake 3.25 CLI](https://cmake.org/cmake/help/v3.25/manual/cmake.1.html) — fixture SHA-256 tooling.
- [OWASP ASVS 5.0.0](https://github.com/OWASP/ASVS/releases/tag/v5.0.0), [V2](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x11-V2-Validation-and-Business-Logic.md), [V5](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/en/0x14-V5-File-Handling.md) — current verification category names relevant to parsing and save-file staging.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — current CMake project declarations and exact dependency pin were read directly; no new package is recommended.
- Architecture: MEDIUM — source contracts and accepted phase choices are clear; the project’s real save-span mapping and process restart proof still require runtime implementation/verification.
- Pitfalls: MEDIUM — core lifetime/generation facts are pinned-source facts; concurrency semantics and fixture continuation remain to be established by implementation tests.

**Research date:** 2026-11-01
**Valid until:** 2026-12-01 for stable project/source contracts; recheck Apple/CMake/OWASP references if scope or toolchain changes.
