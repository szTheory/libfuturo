# Phase 13: Battery-Free Fresh-Process Snapshot Restore - Research

**Researched:** 2026-11-05  
**Domain:** C adapter state identity, native snapshot restore, process supervision, and installed-consumer qualification  
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **D-01:** A versioned LibFuturo snapshot envelope must bind envelope version, a deterministic LibFuturo build identity, exact Nesturbator build and native state format, profile, effective configuration/options, and a cryptographic digest of the exact loaded content. Reject identity mismatches before native restore. The successful-load epoch remains a same-instance stale-state guard only; it is not cross-process identity.
- **D-02:** Compute SHA-256 over the exact content bytes accepted by successful load and retain the digest with adapter state for comparison during restore. The public LibFuturo restore path enforces this identity; a host-only wrapper is not a substitute. Prefer a small, auditable owned helper with recorded provenance/license and independent known-answer coverage; add no external runtime crypto dependency unless concrete evidence shows the owned helper is unsuitable.
- **D-03:** Do not treat the current short Git revision plus generic -dirty suffix as a sufficient exact LibFuturo build identity: separate dirty builds can share that value. Strengthen the deterministic build fingerprint and bind actual library/core artifact hashes in qualification evidence. This is an exact-build guard for this route, not a cross-build portability promise.
- **D-04:** SHA-256 and the existing native CRC are integrity/identity checks, not authentication. Do not claim that an unkeyed digest prevents deliberate checkpoint rewriting or that the in-process trusted core is isolated.

### Refusal safety
- **D-05:** Validate envelope version, extent, identity, and bounds before calling the native loader. For this exact pinned Nesturbator route, rely on its documented validate-before-apply state-load behavior to reject corrupt native payloads without changing the receiver; commit LibFuturo continuation bookkeeping only after native restore succeeds.
- **D-06:** Exercise truncated envelope input and corrupted native payload separately. After each refusal, prove the receiver is unchanged with independent literal continuation. Do not add a duplicate envelope checksum or staged clone/rollback path unless review or evidence invalidates the pinned loader's rejection guarantee.

### Process lifecycle and qualification evidence
- **D-07:** Use one shared shell supervisor around public consumer capture/restore modes for Process A and Process B. A must capture, successfully write and close the checkpoint, destroy its instance, and exit orderly. The supervisor must wait for A's successful status and close marker before it starts B. B must reopen and verify the exact checkpoint bytes, create a fresh instance, load the matching content/configuration, restore, and match independent literal frame/tick/video/audio expectations.
- **D-08:** Run the same lifecycle supervisor for source and relocated installed consumers. Use run-scoped scratch artifacts and bind ordered process events, statuses, route, exact core/profile/configuration/content identity, LibFuturo/core builds, target, checkpoint digest, and consumer/package artifact hashes. Fail closed on missing close evidence, nonzero/timeout/cancelled children, incorrect event order, byte/identity mismatch, or missing required evidence. The installed route must not depend on checkout, build, or staging paths.
- **D-09:** Keep all acceptance within the roadmap's local macOS arm64 boundary. Preserve the existing exact fixture and independent oracles; do not add crash durability, portability, another profile/core, hosted CI, hardware, release, publication, or sibling-repository work.

### the agent's Discretion

Choose the private envelope field layout and encoding, the deterministic LibFuturo build-fingerprint inputs, helper boundaries, subprocess mode names, run-manifest format, and required-result row names. Preserve the exact identity and refusal postconditions above. A fingerprint must distinguish builds rather than merely report that a checkout is dirty; artifact hashes in the report do not replace runtime envelope checks. Keep the implementation dependency-light and document copied helper provenance and license.

### Deferred Ideas (OUT OF SCOPE)
No new ideas were added during discussion. Existing roadmap deferrals remain: battery-backed fresh-process restore and save-revision recovery, crash/power-loss durability, cross-build/core/platform portability, other profiles/cores, browser or hardware qualification, rewind/rollback/netplay, and shared ABI or snapshot-format standardization.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| SNAP-09 | A host can write captured battery-free snapshot bytes to a host-managed checkpoint, successfully close it, orderly stop Process A, then start Process B, reopen and verify the checkpoint bytes, load the exact same content/configuration using the exact same LibFuturo/core build, and restore into a fresh instance. | Shared supervisor lifecycle, host close evidence, byte verification, and fresh public API consumer in both routes. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:18]` |
| SNAP-10 | A fresh-process snapshot restore is accepted only when its identity matches the snapshot-envelope version, exact LibFuturo and core builds, native state format, profile, effective configuration/options, and exact loaded-content digest; the per-instance successful-load epoch is not used as stable identity. | Envelope fields, deterministic build fingerprint, retained content digest, and epoch-independent restore preflight. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:19]` |
| SNAP-11 | The receiver refuses a snapshot with a wrong build or profile/configuration identity, or a digest for different content of the same byte length, before mutating the receiver; the receiver's independent literal continuation remains unchanged after each refusal. | Preflight each identity and prove each refusal with receiver continuation; adversarial same-length-content control must not be rejected only by the native ROM CRC. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:23]` |
| SNAP-12 | The receiver refuses corrupt and truncated checkpoint data before mutation, and independent continuation proves that each refused restore preserves the receiver state. | Separate short outer extent from intact-envelope/corrupt-native-payload cases; the pinned native loader's validate-before-apply path supports the latter. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:24]` |
| SNAP-13 | After a valid restore, replaying the fixed input/work sequence in Process B matches independent literal frame, tick, video, and audio expectations; expected values do not come from the restore run itself. | Reuse source-authored fixed input and literal output oracle in Process B; include a wrong-oracle negative control. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:28]` |
| QUAL-02 | Source and relocated installed consumers each prove Process A checkpoint write/close/orderly shutdown and Process B reopen/fresh-instance restore, with identity-bound evidence for the exact LibFuturo/core build, Nesturbator `v0.1.12` / `2338608ab184f040620a30d17756f5e06a42d4e3` pin, `nesturbator-ntsc-v1` profile, `nesturbator-default` configuration, generated battery-free content, and local macOS arm64 artifacts. Both routes include wrong-build/profile, different same-length content, corrupt/truncated input, literal continuation, and refusal-preserves-receiver controls; missing, mismatched, or failed required evidence does not qualify. | Extend the canonical CTest/relocation result inventory with ordered event records, source and moved package/consumer hashes, target and checkpoint digest, negative controls, and fail-closed report validation. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:29]` |
| DOC-02 | The public snapshot contract and Nesturbator profile describe the stable identity fields, disregard of the per-instance load epoch for cross-process identity, host-owned file I/O, the orderly-restart boundary, and the evidence limits consistently. | Update `docs/contract.md` and `docs/nesturbator-profile.md` to the same exact identity and orderly-restart scope. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:30]` |

The quoted descriptions above preserve the requirement text verbatim. `[VERIFIED: .planning/workstreams/machine-state/REQUIREMENTS.md:18-30]`
</phase_requirements>

## Summary

Phase 13 should extend the existing private Nesturbator envelope and adapter seam, then qualify it through a shared shell supervisor that launches two distinct public-consumer processes for both source and relocated installed routes. The current adapter already validates envelope metadata before native restore and publishes saved continuation only after native success. The exact pinned Nesturbator loader also performs a full validation pass before its apply pass; its source documents that apply cannot fail. Those two guarantees support a compact preflight/commit design without cloning a machine or adding rollback state. `[VERIFIED: src/nesturbator_adapter.c:840-940]` `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]`

The main implementation gaps are stable cross-process content/build identity and actual process separation. The current envelope binds core/profile/configuration, content size, and successful-load epoch, but not a LibFuturo build fingerprint or exact content digest. The current CMake ID is a short commit plus a generic dirty marker; that does not distinguish two different dirty source trees. `[VERIFIED: src/nesturbator_adapter.c:28-54,80-102]` `[VERIFIED: CMakeLists.txt:35-58]`

**Primary recommendation:** Add an adapter-owned SHA-256 digest of the exact successfully loaded bytes; preflight it with a deterministic, target-specific LibFuturo build fingerprint and existing core/profile/config/native-format identities; retain epoch only for same-instance freshness; keep native state validation delegated to the exact pinned loader. Then implement one shared, bounded shell supervisor and feed both source and relocated consumers through it, binding its ordered events and exact artifacts into the existing required-result gate. `[RECOMMENDATION]`

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Stable snapshot identity and refusal | LibFuturo API/adapter | Native core | Adapter owns the public snapshot contract and envelope preflight; the core owns native-state validation and application. `[VERIFIED: include/libfuturo/libfuturo.h:199-225]` `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]` |
| Checkpoint file lifecycle | Host process | Public LibFuturo consumer | Host writes/closes and reopens bytes; LibFuturo captures/restores caller-owned memory only. `[VERIFIED: docs/contract.md:177-220]` |
| Fresh-process orchestration | Qualification harness | Host process | Shell supervisor orders Process A success/close before starting B and collects child status/event evidence. `[VERIFIED: .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-CONTEXT.md:29-32]` |
| Independent continuation oracle | Consumer test | Test/report harness | Consumer checks literal frame, tick, video, and audio outcomes; result validator rejects wrong/missing oracle evidence. `[VERIFIED: tests/nesturbator_session.c:4290-4310]` |

ASCII flow:

```text
Process A consumer -> lf_* capture -> host writes + closes checkpoint -> A exits
             shared shell supervisor verifies A status and close marker
Process B consumer <- reopens + verifies bytes <- checkpoint
       -> fresh instance -> load matching content -> lf_* restore
       -> literal frame/tick/video/audio oracle -> bound qualification report
```

## Standard Stack

### Core

| Component | Version | Purpose | Why Standard |
|-----------|---------|---------|--------------|
| C | C17 | Adapter, digest helper, public consumer modes. | Existing project standard. The source contains `set(CMAKE_C_STANDARD 17)` and `set(CMAKE_C_STANDARD_REQUIRED ON)`. `[VERIFIED: CMakeLists.txt:1-6]` |
| CMake / CTest | Minimum CMake 3.25; CTest from CMake | Build, source route registration, timeouts, required test inventory. | Existing canonical local build/test path. The source contains `cmake_minimum_required(VERSION 3.25)` and `include(CTest)`. `[VERIFIED: CMakeLists.txt:1-9]` |
| Nesturbator | `v0.1.12`, source `2338608ab184f040620a30d17756f5e06a42d4e3` | Native machine state and restore for the selected profile. | Exact phase pin. `[VERIFIED: .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-CONTEXT.md:20,29-32]` |
| POSIX shell + existing process-tree helper | `/bin/sh` route, existing bounded child runner | Shared Process A/Process B supervisor and timeout/cancellation cleanup. | Reuses the existing relocation process-tree pattern and keeps one supervisor contract for both routes. `[VERIFIED: tests/installed-consumer/relocate-bounded-stage.sh:50-155]` |

The current project configuration sets C17 and a CMake minimum. Exact source quote: `cmake_minimum_required(VERSION 3.25)`, `set(CMAKE_C_STANDARD 17)`, `set(CMAKE_C_STANDARD_REQUIRED ON)`, and `include(CTest)`. `[VERIFIED: CMakeLists.txt:1-9]`

No new runtime package is recommended, so the external-package legitimacy audit is not applicable. Use the locally owned helper boundary and existing CMake/CTest/shell infrastructure. `[RECOMMENDATION]`

### Supporting

| Component | Version | Purpose | When to Use |
|-----------|---------|---------|-------------|
| NIST SHA-256 | FIPS 180-4 | Digest exact loaded content bytes. | Use for content identity; it is unkeyed and does not authenticate a checkpoint. `[CITED: https://csrc.nist.gov/pubs/fips/180-4/upd1/final]` |
| NIST CAVP SHA vectors | FIPS 180-4 response vectors | Independent known-answer verification for the helper. | Use selected vectors as informal correctness checks; they do not imply CAVP validation. `[CITED: https://csrc.nist.gov/projects/cryptographic-algorithm-validation-program/Secure-Hashing]` |
| CMake SHA-256 tools | Existing `cmake -E sha256sum` | Qualification evidence hashes for checkpoint and artifacts. | Hash artifacts/reports externally; runtime envelope identity still needs its own build fingerprint and content digest. `[VERIFIED: cmake/ExpectNesturbatorSaveRestart.cmake:56-69]` |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Small owned helper | External runtime crypto package | A package would add an unnecessary runtime dependency for one SHA-256 function and is contrary to the locked dependency decision unless a concrete unsuitability is found. `[VERIFIED: 13-CONTEXT.md:21]` |
| One shared shell supervisor | Separate CMake and relocation lifecycle drivers | Existing CMake process invocations show ordered child execution, but separate lifecycle logic can drift from the explicit D-07 shared-supervisor contract. `[VERIFIED: cmake/ExpectNesturbatorSaveRestart.cmake:71-103]` `[RECOMMENDATION]` |
| Loader's validate-before-apply contract | Staged core clone plus restore/rollback | Adds a second machine state and complex rollback path without evidence that the pinned loader violates its guarantee. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]` |

## Project Constraints (from AGENTS.md)

- Keep the selected implementation limited to LibFuturo and the exact Nesturbator route. Do not edit or run sibling repositories; this research does not authorize work there. `[VERIFIED: AGENTS.md]`
- Keep one canonical core implementation with a thin adapter; the native core stays in-process and is not crash-isolated. `[VERIFIED: AGENTS.md]`
- Keep host file I/O and durable storage policy outside core semantics. Do not describe orderly process restart as crash, abrupt-termination, or power-loss durability. `[VERIFIED: AGENTS.md]` `[VERIFIED: .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-CONTEXT.md:13,30-32]`
- Preserve the exact generated fixture and independent literal oracles. Do not add commercial ROM/BIOS/protected content to source, logs, or fixtures. `[VERIFIED: AGENTS.md]` `[VERIFIED: docs/nesturbator-seams.md:48-77]`
- Keep acceptance on local macOS arm64 and through source plus relocated installed public consumers. Do not broaden to hosted CI, hardware, publication, release, other profiles/cores, or portability. `[VERIFIED: 13-CONTEXT.md:29-36]`
- Align the public contract, profile docs, tests, and report with the implementation; use the canonical `./scripts/check.sh` route after implementation. `[VERIFIED: .planning/config.json:42]` `[VERIFIED: AGENTS.md]`

## Architecture Patterns

### System Architecture Diagram

```text
                         one shared shell supervisor
             ┌──────────────────┴──────────────────┐
             │                                     │
  Process A public consumer              Process B public consumer
  generated content + fresh instance      generated content + fresh instance
  lf_* capture -> bytes                    exact bytes -> lf_* restore
  host write -> successful close           identity preflight -> native apply
  destroy -> orderly exit                  literal continuation oracle
             └──────────── run-scoped checkpoint ─────────────┘
                                      │
                       required-result / artifact validator
```

The host process owns the checkpoint file; the adapter owns snapshot identity and continuation; Nesturbator owns native-state validity/application. This split follows the current public contract and the exact pinned loader. `[VERIFIED: docs/contract.md:177-220]` `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]`

### Recommended Project Structure

Keep the work in existing components; no new subsystem is necessary. The adapter owns the private envelope and successful-load identity; source and installed consumer files own public behavior checks; the relocation shell owns installation isolation; the required-results validator owns fail-closed evidence. `[VERIFIED: src/nesturbator_adapter.c:347-397,840-940]` `[VERIFIED: tests/installed-consumer/relocate-consumer.sh:1045-1317]` `[VERIFIED: cmake/ValidateRequiredResults.cmake:843-902]`

### Pattern 1: Deterministic Build Identity

**What:** Embed a deterministic build fingerprint into the private snapshot identity and record actual built archive/executable hashes in qualification evidence. `[RECOMMENDATION]`

**Why:** The current CMake source says:

```cmake
set(LIBFUTURO_BUILD_ID "unversioned")
COMMAND "${GIT_EXECUTABLE}" rev-parse --short=12 HEAD
string(APPEND LIBFUTURO_BUILD_ID "-dirty")
```

`[VERIFIED: CMakeLists.txt:35-58]` That gives a short revision and one generic dirty suffix, so distinct dirty input sets can share a runtime value. The library and instrumented test library currently receive that same build-ID macro. The source states:

```cmake
add_library(libfuturo STATIC src/synthetic.c src/nesturbator_adapter.c)
add_library(libfuturo_test STATIC src/synthetic.c src/nesturbator_adapter.c)
LF_NESTURBATOR_TESTING=1
"LF_BUILD_ID=\"${LIBFUTURO_BUILD_ID}\""
```

`[VERIFIED: CMakeLists.txt:62-93]`

The selected adapter currently defines the profile/config/core build identity as:

```c
static const char k_profile_id[] = "nesturbator-ntsc-v1";
static const char k_configuration_id[] = "nesturbator-default";
static const char k_build_id[] = "nesturbator-" LF_NESTURBATOR_SOURCE_REVISION;
```

`[VERIFIED: src/nesturbator_adapter.c:59-65]` Keep the exact profile/configuration/core pin in the envelope, but add the separate LibFuturo fingerprint. The public load result exposes the effective configuration identifier; bind the returned semantic value, not an allocator address. The current create-options declaration is:

```c
typedef struct lf_create_options {
  size_t struct_size;
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
} lf_create_options;
```

`[VERIFIED: include/libfuturo/libfuturo.h:71-76,95-100]` These fields are allocation hooks, so do not serialize callback or context pointer values as machine identity. If a later option changes machine behavior, encode its canonical semantic value. `[RECOMMENDATION]`

The current envelope writer and reader use the same literal version:

```c
snapshot_put_u32(header + LF_SNAPSHOT_VERSION_OFFSET, 1U);
snapshot_get_u32(source + LF_SNAPSHOT_VERSION_OFFSET) != 1U
```

`[VERIFIED: src/nesturbator_adapter.c:696,871-876]` Adding identity fields changes the private envelope contract; version it explicitly and keep the old format rejected by this route. `[RECOMMENDATION]`

**Recommended fingerprint inputs:** a canonical manifest of the exact source/header inputs compiled into the adapter, the full repository revision, effective target compile definitions/options, compiler identity/version, and target/architecture; SHA-256 that manifest during configure/build and embed the resulting fixed-width ID. Include any generated helper source and core source pin; keep path names normalized and exclude mtimes, build paths, and nondeterministic status text. Build per target so the normal installed library and instrumented source-test adapter cannot silently alias. Bind the actual `libfuturo`, core archive, and consumer executable hashes in evidence as an additional exact-artifact record. Runtime fingerprint equality proves the selected encoded identity; artifact hashes identify the exact qualification products. `[RECOMMENDATION]`

**Adversarial boundary:** Do not derive the runtime ID only from tracked `git diff` output: new untracked but compiled source would escape it. Do not add archive self-hashing at runtime or substitute report hashes for envelope preflight. These would either omit actual build inputs or be unavailable to the running static library. `[RECOMMENDATION]`

### Pattern 2: Content Digest and Commit-After-Success Seam

**What:** Hash the borrowed content span synchronously before invoking the core, keep the candidate digest local, then copy it into adapter state only after native load succeeds. `[RECOMMENDATION]`

The current adapter validates the load request and content bound, determines the selected content route, calls `nesturbator_load_cartridge`, returns on failure, and only then advances the successful-load epoch and publishes loaded state. The source includes:

```c
core_status = nesturbator_load_cartridge(state->core, request->content_data,
                                          request->content_size_bytes);
if (core_status != NESTURBATOR_OK) {
  return map_core_status(core_status);
}
state->successful_load_epoch += 1U;
state->content_size_bytes = request->content_size_bytes;
```

`[VERIFIED: src/nesturbator_adapter.c:347-396]` The public request content is borrowed for the call, so calculate before return and retain only the digest, never the caller pointer. `[VERIFIED: include/libfuturo/libfuturo.h:87-100,232-234]`

The configured content cap is:

```c
#define LF_NESTURBATOR_MAX_CONTENT_BYTES (64U * 1024U * 1024U)
```

`[VERIFIED: src/nesturbator_adapter.c:17]` SHA-256 has a message-length bound below `2^64` bits; this content cap is comfortably below that bound. Check `size <= UINT64_MAX / 8` before converting byte length to a bit count, use checked `size_t`/`uint64_t` conversions, and reject helper failure before entering the core. `[CITED: https://nvlpubs.nist.gov/nistpubs/fips/NIST.FIPS.180-4.pdf]` `[VERIFIED: src/nesturbator_adapter.c:606-629]`

Use a small incremental helper over the existing in-memory bytes: it can process blocks directly without allocating or copying the content and gives tests coverage for update boundaries. The source tree already contains a fixture-scoped SHA-256 context:

```c
typedef struct lf_nesturbator_fixture_sha256_context {
  uint32_t state[8];
  uint64_t bit_count;
  uint8_t block[64];
  size_t block_bytes;
} lf_nesturbator_fixture_sha256_context;
```

`[VERIFIED: tests/nesturbator_save_fixture.h:92-97]` Decide whether to extract/refactor that implementation or add a focused production helper only after verifying its authoring/provenance and license. Keep the helper private; do not export crypto as public API. Record provenance/license in the source if code is copied. `[RECOMMENDATION]` `[CITED: https://www.rfc-editor.org/rfc/rfc6234.html#section-8.1.1]`

For known-answer coverage, check the empty message, `abc`, and vectors across SHA-256 block/padding boundaries; include chunked updates if the helper exposes a streaming interface. Use NIST CAVP response vectors as independent expected values, and state that these are informal correctness checks, not formal CAVP validation. `[CITED: https://csrc.nist.gov/projects/cryptographic-algorithm-validation-program/Secure-Hashing]`

### Pattern 3: Fresh-Process Supervisor and Evidence

**What:** Both routes invoke the same shell supervisor; it captures Process A status and close marker, then starts Process B only after both are successful. B verifies exact checkpoint length and bytes, creates a fresh instance, loads the same content/configuration/build, restores, and checks literal continuation. `[VERIFIED: 13-CONTEXT.md:29-32]`

**Lifecycle invariants:** Record event order rather than just pass markers: `A-start`, `A-capture`, `checkpoint-write-complete`, `checkpoint-close-success`, `A-destroy`, `A-exit-success`, `B-start`, `checkpoint-open`, `checkpoint-bytes-verified`, `B-fresh-create`, `B-load`, `B-restore`, `B-oracle`, `B-exit`. Do not launch B on an A failure, timeout, cancellation, missing close marker, or bad exit. A successful `fclose` plus orderly process exit is the accepted host boundary; do not insert `fsync` or claim abrupt/power failure durability. `[RECOMMENDATION]` `[VERIFIED: 13-CONTEXT.md:13,29-32]`

Existing CMake save/restart code already applies per-child timeouts and launches writer before restorer, but it is a separate CMake driver and models battery media. The relevant sequence is `execute_process(... --save-writer ...)` followed by `execute_process(... --save-restorer ...)`. `[VERIFIED: cmake/ExpectNesturbatorSaveRestart.cmake:71-103]` Use its bounded-run and exact-marker discipline as a pattern, but implement the approved shared supervisor once. The relocation runner already starts child process groups, applies a timeout, cancels/joins the process tree, captures status, and rejects timeouts/nonzero exits. `[VERIFIED: tests/installed-consumer/relocate-bounded-stage.sh:50-155]`

For installed acceptance, the supervisor and any executable inputs it needs must be available from the relocated scratch consumer before checkout/build/staging paths are hidden. Keep report paths relative; record moved package and consumer hashes. The current relocation route already masks original paths and invokes installed snapshot coverage, while the canonical check script and CMake validator maintain exact required inventories and evidence controls. `[VERIFIED: tests/installed-consumer/relocate-consumer.sh:1045-1317]` `[VERIFIED: scripts/check.sh:227-270,437-456]` `[VERIFIED: cmake/ValidateRequiredResults.cmake:843-902]`

Qualification evidence should bind route, ordered lifecycle events and statuses, checkpoint byte count/digest, content digest and extent, exact core/profile/config/state format, LibFuturo fingerprint, target, actual LibFuturo/core archive hashes, consumer executable hash, and format/schema ID. The result validator should require A-close-before-B-start and B-oracle evidence, not merely a final success string. Add negative evidence controls for missing/reordered events, missing close, wrong checkpoint bytes, nonzero/timeout/cancelled A or B, wrong runtime/build identity, and missing artifact hash. `[VERIFIED: 13-CONTEXT.md:29-32]` `[RECOMMENDATION]`

### Anti-Patterns to Avoid

- **Retaining caller content:** The public load span is borrowed only for the call; store a fixed-size digest, not the pointer. `[VERIFIED: include/libfuturo/libfuturo.h:87-100,232-234]`
- **Using load epoch as cross-process identity:** A fresh instance has its own session; keep epoch only for same-instance stale-checkpoint rejection. `[VERIFIED: 13-CONTEXT.md:20-22]`
- **Duplicating native state CRC or cloning the core:** The pinned loader validates state before apply; rely on that source-backed guarantee unless evidence invalidates it. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]`
- **Treating a digest as authentication:** No secret key is involved; it identifies content and catches accidental mismatch, not deliberate rewrite. `[VERIFIED: 13-CONTEXT.md:23]`
- **Proving same-length mismatch only with a foreign native state:** That can fail due to the core's own cartridge identity checks even when adapter digest comparison is absent. Make the native payload otherwise valid for the receiving content so the test specifically exercises the outer content digest. `[RECOMMENDATION]`
- **Starting B after “write attempted”:** Require successful writes, successful close, A teardown/exit, and exact file bytes before B. `[VERIFIED: 13-CONTEXT.md:29-31]`

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Native state validation/apply | A second parser or cloned-core rollback layer | Pinned Nesturbator `nesturbator_load_state` validate/apply contract | Exact pinned source checks metadata, payload CRC and all state ranges before applying; apply is documented as non-failing. `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]` |
| SHA implementation validation | Self-derived expected digest or round-trip-only test | NIST CAVP known-answer vectors | A helper should be checked against independent standard vectors; CAVP explicitly limits vector use to informal verification. `[CITED: https://csrc.nist.gov/projects/cryptographic-algorithm-validation-program/Secure-Hashing]` |
| Host file lifecycle | Snapshot persistence inside the adapter | Host consumer and shared process supervisor | Host owns checkpoint I/O and policy; adapter accepts caller-owned bytes. `[VERIFIED: docs/contract.md:210-220]` |
| Exact artifact identification | Runtime archive self-hash or a generic `-dirty` value | Embedded deterministic input fingerprint plus external artifact hashes | The process can enforce its compiled identity; qualification can independently identify shipped bytes. Current generic dirty suffix is not input-specific. `[VERIFIED: CMakeLists.txt:35-58]` |

**Key insight:** The safest small change preserves the existing adapter ordering: validate outer identity, call the pinned native validator/apply, then publish continuation. New content/build fields belong in the existing envelope preflight; exact process ordering belongs in the shared host test supervisor. `[VERIFIED: src/nesturbator_adapter.c:840-940]` `[RECOMMENDATION]`

## Common Pitfalls

### Pitfall 1: “Dirty” is not a deterministic build fingerprint

**What goes wrong:** Two builds with different local edits can embed the same current short revision plus `-dirty` ID. **Why:** The ID reports a dirty state, not the content of that state. **How to avoid:** Hash a canonical manifest of relevant compile inputs/options and target/compiler identity, then report the hashes of actual archives and consumer binaries. **Warning sign:** A deliberate change to an adapter input leaves the embedded ID unchanged. The source currently appends a fixed `-dirty` suffix to the short revision. `[VERIFIED: CMakeLists.txt:35-58]` `[RECOMMENDATION]`

### Pitfall 2: Same-length content test does not reach the new guard

**What goes wrong:** A test appears to cover content identity but actually passes because Nesturbator rejects a mismatched native cartridge identity. **How to avoid:** Construct a different same-length generated battery-free content input, then pair it with native state valid for the B receiver while carrying the wrong content digest, or otherwise instrument/assert the outer refusal occurred before native entry. The source-only test hook can observe native restore attempts; keep it private and do not expose it through the installed API. `[VERIFIED: src/nesturbator_adapter.c:923-929]` `[RECOMMENDATION]`

### Pitfall 3: Corruption and truncation are collapsed

**What goes wrong:** A truncated file only proves outer extent validation; it does not prove native corrupt-state rejection. **How to avoid:** Test truncation separately from a full-size envelope with a corrupted native payload. For the latter, keep the outer header and content identity intact so it reaches the pinned loader. After each refusal, advance the receiver against the independent literal control. `[VERIFIED: 13-CONTEXT.md:25-27]` `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]`

### Pitfall 4: Partial commit on a failed replacement load or restore

**What goes wrong:** Digest or adapter continuation changes before native load/restore succeeds, poisoning subsequent snapshots or receiver continuation. **How to avoid:** Keep candidate digest and decoded envelope fields local; commit them only after native success, in the same style as the existing load and restore code. `[VERIFIED: src/nesturbator_adapter.c:347-396,840-940]`

### Pitfall 5: Process evidence is only a success marker

**What goes wrong:** The shell launches B when A is still writing, B runs in the same process, or a missing/failed close is hidden by an exit marker. **How to avoid:** Enforce strict event ordering and require independent A/B PIDs/process facts, statuses, close success, exact reopen bytes, timeouts, cancellation result, and report field validation. Keep the same shared supervisor for both routes. `[VERIFIED: 13-CONTEXT.md:29-32]` `[RECOMMENDATION]`

### Pitfall 6: Hash overflow, unbounded read, or acceptance of a file suffix

**What goes wrong:** Size-to-bit conversion wraps, header plus payload arithmetic overflows, or the consumer silently ignores trailing data. **How to avoid:** Bound content/extent first, use checked integer conversion and subtraction-based size checks, require exact checkpoint size and byte equality, and reject trailing bytes. The current adapter has explicit `size_t`/`uint64_t` conversion helpers that can guide the new field checks. `[VERIFIED: src/nesturbator_adapter.c:606-629]` `[RECOMMENDATION]`

### Pitfall 7: Report omits the exact artifact under test

**What goes wrong:** A passing source test or relocated package is reported without proving which archive and executable actually ran. **How to avoid:** Include source test library/core hashes and moved installed library/core/consumer hashes; make missing, malformed, and wrong hashes fail through required-result controls. Existing installed validation already expects archive and executable identities, so extend rather than bypass it. `[VERIFIED: cmake/ValidateRequiredResults.cmake:843-902]` `[RECOMMENDATION]`

## Code Examples

### Digest commit order (pseudocode)

```text
validate request and enforce content bound
candidate_digest = SHA256(exact borrowed content span)
if digest computation fails: return without changing loaded adapter state
native_result = load native content from that same span
if native_result fails: discard candidate_digest; preserve prior adapter identity
store candidate_digest with the newly successful content identity
reset load-session continuation as existing successful-load path does
```

This follows the current native-load-then-state-publication order; it stores no borrowed pointer. `[VERIFIED: src/nesturbator_adapter.c:347-396]` `[VERIFIED: include/libfuturo/libfuturo.h:87-100,232-234]` `[RECOMMENDATION]`

### Restore preflight and native commit (pseudocode)

```text
check envelope magic/version/extent and checked lengths
compare LibFuturo build, core/state-format, profile/configuration/options
compare exact loaded-content digest and validate continuation fields
if any outer check fails: return without native call or adapter mutation
call pinned native load_state(payload)
if native rejection: return; pinned loader preserves native receiver state
commit saved adapter continuation only after native success
```

The current adapter already uses this outer-check/native-call/commit-after-success shape; the new checks belong before that native call. `[VERIFIED: src/nesturbator_adapter.c:840-940]` `[CITED: https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L531-L590]` `[RECOMMENDATION]`

### Shared supervisor (control-flow sketch)

```sh
run Process-A with timeout and capture status
require successful close event and successful orderly exit
verify checkpoint exact length and bytes against Process-A capture evidence
only then run Process-B with timeout
require fresh-instance restore and literal-oracle markers
write ordered event/status/artifact evidence; reject missing or reordered facts
```

Use the existing process-tree cleanup approach for timeout/cancel handling, and keep both route invocations on this same script. `[VERIFIED: tests/installed-consumer/relocate-bounded-stage.sh:50-155]` `[VERIFIED: 13-CONTEXT.md:29-32]` `[RECOMMENDATION]`

## State of the Art

| Existing approach | Phase 13 approach | Change | Impact |
|-------------------|-------------------|--------|--------|
| Same live instance and successful-load epoch are part of snapshot identity. | Stable envelope identity includes exact content digest and LibFuturo build fingerprint; epoch remains local stale-state protection. | Phase 13 decision. `[VERIFIED: docs/contract.md:177-185]` `[VERIFIED: 13-CONTEXT.md:20-22]` | A fresh B instance can accept only the matching identity without sharing A's epoch. |
| Existing source snapshot proof captures/restores within one consumer process. | Shared supervisor proves A close/exit before B starts, then B restores in a fresh instance. | Phase 13 requirement. `[VERIFIED: tests/nesturbator_session.c:3696-3915]` `[VERIFIED: 13-CONTEXT.md:29-31]` | Same-process replay no longer stands in for process restart. |
| CMake build ID uses short revision and generic dirty suffix. | Deterministic build-input fingerprint plus artifact hashes in evidence. | Explicit D-03. `[VERIFIED: CMakeLists.txt:35-58]` `[VERIFIED: 13-CONTEXT.md:22]` | Different dirty builds become distinguishable within this qualification route. |

**Deprecated/outdated:** Treating the current per-instance epoch as cross-process identity or treating the current generic dirty marker as an exact build identity. Both conflict with settled Phase 13 decisions. `[VERIFIED: 13-CONTEXT.md:20-22]`

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `[ASSUMED]` A canonical SHA-256 manifest over relevant source, definitions, compiler/toolchain and target inputs is the smallest fingerprint that distinguishes meaningful builds for this local route. | Architecture Patterns | Missing a behavior-affecting input could let distinct builds compare equal; planning should enumerate exact fingerprint inputs and include a deliberate mismatch control. |
| A2 | `[ASSUMED]` The fixture-scoped SHA-256 code is suitable for extraction only after its authorship and license are established. | Architecture Patterns | Copying code without recorded provenance/license can create a source and distribution obligation. |
| A3 | `[ASSUMED]` The same-length content adversary can be created from generated battery-free fixture variants without adding a new external fixture or tracked ROM. | Common Pitfalls | If no such variant keeps native payload valid, design a focused deterministic test seam to isolate the adapter digest check. |
| A4 | `[ASSUMED]` The existing source-only native-call counter can prove adapter preflight for source tests, while installed-route behavior can be established through public API preservation and explicit result evidence. | Common Pitfalls | Accidentally depending on private test controls in the installed artifact would break the consumer boundary. |

## Open Questions

No material scope question remains. The planner should select exact fingerprint manifest fields, envelope encoding/layout and mode/report names within the recorded discretion. It should keep the two process invocations and failure evidence explicit in executable tasks. `[VERIFIED: 13-CONTEXT.md:34-36]`

## Environment Availability

Version probes only; no build or test was run. `[VERIFIED: environment probe, 2026-11-05]`

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS arm64 | Accepted qualification target | Yes | `Darwin 25.6.0 arm64` | None in this phase; target is fixed. |
| CMake | Configure, build, and CTest | Yes | `4.4.3` | None needed. |
| CTest | Source route and required test inventory | Yes | `4.4.3` | None needed. |
| Apple Clang | C17 compile | Yes | `Apple clang 21.0.0` | None needed. |
| POSIX shell | Shared supervisor/relocation script | Yes | `/bin/sh` available | None needed. |

**Missing dependencies with no fallback:** None observed.

## Validation Architecture

Nyquist validation is enabled and the configured canonical command is `./scripts/check.sh`. The config quote is `"nyquist_validation": true` and `"test_command": "./scripts/check.sh"`. `[VERIFIED: .planning/config.json:21-26,42]` This is the future canonical verification command; it was not executed during research, as instructed.

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest from the existing CMake project; current local tools are CMake 4.4.3 and CTest 4.4.3. `[VERIFIED: CMakeLists.txt:1-9]` `[VERIFIED: environment probe, 2026-11-05]` |
| Config file | `CMakeLists.txt`; it registers required tests and enforces an explicit timeout for each required CTest. `[VERIFIED: CMakeLists.txt:1-9,585-635]` |
| Quick run command | `ctest --test-dir <configured-build-dir> --output-on-failure -R <new-fresh-process-test>` (test name/build directory must be fixed in the plan). `[RECOMMENDATION]` |
| Full suite command | `./scripts/check.sh`. `[VERIFIED: .planning/config.json:42]` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| SNAP-09 | A successful close and orderly A exit precede B exact reopen and fresh public restore. | Two-process integration | `./scripts/check.sh` | No Phase 13 supervisor or A/B modes exist in the phase or consumer file inventory. `[VERIFIED: file inventory, 2026-11-05]` |
| SNAP-10 | Fresh receiver accepts only all matching envelope/build/content identity. | Adapter + process integration | `./scripts/check.sh` | Existing same-instance adapter checks exist; source search found no content-digest or fresh-process implementation. `[VERIFIED: src/nesturbator_adapter.c:80-102,840-940; source search]` |
| SNAP-11 | Each wrong build/profile/config/options and same-length content refusal preserves receiver continuation. | Negative integration/control | `./scripts/check.sh` | Extend source and installed consumer coverage; prove the mismatch is caught by digest preflight rather than native cartridge CRC. `[RECOMMENDATION]` |
| SNAP-12 | Truncation and native payload corruption independently refuse and preserve continuation. | Negative integration | `./scripts/check.sh` | Existing same-instance refusal patterns exist; fresh-process route is missing. `[VERIFIED: tests/nesturbator_session.c:3696-3915; file inventory]` |
| SNAP-13 | B continuation matches independently fixed frame/tick/video/audio values. | Consumer oracle + wrong-oracle control | `./scripts/check.sh` | Existing literal source oracle pattern exists; must execute in B for both routes. `[VERIFIED: tests/nesturbator_session.c:4290-4310]` |
| QUAL-02 | Source and relocated installed routes bind required lifecycle, target, identity, and artifact evidence; controls reject missing/wrong evidence. | Qualification/report integration | `./scripts/check.sh` | Existing result gate and relocation shell exist; add Phase 13 inventory, markers, hashes, and controls. `[VERIFIED: scripts/check.sh:227-270,458-489]` |
| DOC-02 | Public contract and profile consistently document identity and orderly-restart limits. | Documentation/contract traceability | `./scripts/check.sh` | Existing docs and contract traceability test exist; Phase 13 language is not present. `[VERIFIED: docs/contract.md:177-220; docs/nesturbator-profile.md:185-213]` |

### Sampling Rate

- **Per task commit:** Run the focused new CTest target after implementation (target name is a plan choice). `[RECOMMENDATION]`
- **Per wave merge:** Run source and relocated installed consumer tests through the shared supervisor. `[RECOMMENDATION]`
- **Phase gate:** Run `./scripts/check.sh`; require complete source and installed evidence, plus existing required-result negative controls. `[VERIFIED: .planning/config.json:42]` `[RECOMMENDATION]`

### Wave 0 Gaps

- Add a private SHA-256 helper or establish the provenance/license and extraction plan for the fixture-scoped helper; add independent NIST known-answer vectors.
- Extend the adapter state and envelope identity with a successful-load digest and deterministic build fingerprint; update version and docs.
- Add Process A/B public-consumer modes and one shared shell supervisor; connect it to source CTest and relocated installed flow.
- Extend the canonical required-test inventory, markers, evidence parser, artifact hashes, wrong-oracle control, and missing/reordered/timeout/cancel/close result controls.
- Add matching public contract/profile text for cross-process identity, epoch scope, host-owned I/O and orderly-restart-only evidence.

## Security Domain

Security enforcement is enabled at ASVS level 1. The source config states `"security_enforcement": true` and `"security_asvs_level": 1`. `[VERIFIED: .planning/config.json:50-52]` ASVS identifies V2 authentication, V3 session management, V4 access control, V5 validation/sanitization/encoding, and V6 stored cryptography. `[CITED: https://devguide.owasp.org/en/06-verification/01-guides/03-asvs/]`

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | No | This local in-process snapshot route has no user authentication/session identity. `[RECOMMENDATION]` |
| V3 Session Management | No | The per-instance load epoch is machine state freshness, not a user session. `[VERIFIED: 13-CONTEXT.md:20]` |
| V4 Access Control | No | The route has no user/tenant authorization boundary. `[RECOMMENDATION]` |
| V5 Validation, Sanitization and Encoding | Yes | Validate outer envelope version, exact lengths, checked conversions, known fields and bounds before native restore; reject trailing bytes. `[VERIFIED: src/nesturbator_adapter.c:857-921]` `[RECOMMENDATION]` |
| V6 Stored Cryptography | Limited | Use NIST SHA-256 as an unkeyed content identity; use independent known-answer tests and never claim authentication. `[CITED: https://csrc.nist.gov/pubs/fips/180-4/upd1/final]` `[VERIFIED: 13-CONTEXT.md:23]` |

### Known Threat Patterns for C and Shell

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Malformed lengths/offsets in checkpoint | Tampering / DoS | Bound before reads; checked add/subtract and integer conversion; ensure exact extent; reject before native call. `[VERIFIED: src/nesturbator_adapter.c:857-921]` |
| Deliberately rewritten digest and payload | Tampering | State the limit plainly: SHA-256 is unkeyed and gives no authenticity; no key/signature objective exists for this phase. `[VERIFIED: 13-CONTEXT.md:23]` |
| Child timeout leaves process tree alive | DoS / availability | Use the existing process-group supervisor cleanup and treat timeout/cancellation as failure, with no B start after failed A. `[VERIFIED: tests/installed-consumer/relocate-bounded-stage.sh:50-155]` |
| Staging/checkpoint path leaks into installed proof | Information disclosure / test invalidity | Use run-scoped scratch, hide checkout/build/staging paths, record relative evidence paths, and verify the relocated consumer succeeds independently. `[VERIFIED: 13-CONTEXT.md:31]` `[RECOMMENDATION]` |

## Sources

### Primary (HIGH confidence for local implementation facts)

- `src/nesturbator_adapter.c` — current load commit boundary, private envelope/preflight, restore commit boundary, checked extent conversions.
- `include/libfuturo/libfuturo.h` — public caller-owned content/snapshot contract and restore APIs.
- `CMakeLists.txt`, `cmake/ExpectNesturbatorSaveRestart.cmake`, `cmake/ValidateRequiredResults.cmake`, `scripts/check.sh` — current build identity, process/test, artifact and fail-closed evidence patterns.
- `tests/nesturbator_session.c`, `tests/installed-consumer/nesturbator_session.c`, `tests/installed-consumer/relocate-consumer.sh`, `tests/installed-consumer/relocate-bounded-stage.sh` — consumer oracle, relocation, timeout, and process-tree patterns.
- `.planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-CONTEXT.md`, `.planning/workstreams/machine-state/REQUIREMENTS.md`, `.planning/WORKFLOW.md`, `.planning/PROJECT.md`, `AGENTS.md` — accepted decisions, requirement scope, workflow and authority constraints.

### External primary sources (MEDIUM confidence)

- [Nesturbator state API at pinned commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h) — API rejection guarantee, exact state size and receiver preservation.
- [Nesturbator state loader at pinned commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c) — exact validate-before-apply implementation.
- [NIST FIPS 180-4](https://csrc.nist.gov/pubs/fips/180-4/upd1/final) — SHA-256 specification.
- [NIST FIPS 180-4 PDF](https://nvlpubs.nist.gov/nistpubs/fips/NIST.FIPS.180-4.pdf) — SHA-256 block/digest/message-size properties.
- [NIST CAVP Secure Hashing](https://csrc.nist.gov/projects/cryptographic-algorithm-validation-program/Secure-Hashing) — SHA response vectors and their informal verification limit.
- [RFC 6234](https://www.rfc-editor.org/rfc/rfc6234.html) — illustrative SHA reference implementation and source/binary notice/license conditions.
- [OWASP ASVS Developer Guide](https://devguide.owasp.org/en/06-verification/01-guides/03-asvs/) — relevant verification categories.

No secondary or training-only source was used for a factual implementation claim. Package versions were not researched because this phase adds no external package.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — source CMake settings and current local tool versions were inspected.
- Architecture: HIGH — based on the current adapter, public contract, consumer and relocation code; external native behavior is supported by exact pinned upstream source.
- Pitfalls: MEDIUM — adapter and harness risks are source-backed; the recommended fingerprint composition is a design recommendation still to be finalized in the plan.

**Research date:** 2026-11-05  
**Valid until:** 2026-12-05 for the in-repository patterns; recheck the pinned source only if the accepted core revision changes.
