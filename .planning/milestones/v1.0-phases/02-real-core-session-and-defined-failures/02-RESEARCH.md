# Phase 02: Real-Core Session and Defined Failures - Research

**Researched:** 2026-10-31  
**Domain:** Native C emulator adapter, frame-oriented NES execution, load transactions, bounded I/O, deterministic failure tests  
**Confidence:** MEDIUM — exact pinned source and the existing SDK were inspected; the full adapter session, generated fixture, and load-failure behavior have not been run.

## User Constraints

No Phase 02 `CONTEXT.md` exists (`init.phase-op` reported `has_context: false`), so there are no phase-specific Decisions, Discretion areas, or Deferred Ideas to copy. Use the approved Phase 02 scope and the project constraints below. The accepted upstream input is the public nesturbator commit `2338608ab184f040620a30d17756f5e06a42d4e3`, already pinned in the current build file. `[VERIFIED: cmake/NesturbatorProbe.cmake:3-4]` — verbatim: `set(_nesturbator_commit "2338608ab184f040620a30d17756f5e06a42d4e3")`.

## Phase Requirements

<phase_requirements>

| ID | Description | Research Support |
|----|-------------|------------------|
| CORE-03 | A host can load bounded content and effective machine configuration, with refused load/validation/allocation failure preserving the prior usable session as specified. `[VERIFIED: .planning/REQUIREMENTS.md:21]` | Bound and classify content before the core call; preallocate adapter resources; commit adapter metadata only after successful load; compare a failed-load session against an untouched same-sequence control. |
| CORE-08 | A host can distinguish invalid, unsupported, over-limit and resource-exhaustion results and determine their documented state effects without treating partial guest progress as full success. `[VERIFIED: .planning/REQUIREMENTS.md:26]` | Keep status, stop reason, completed-frame progress, output-valid flags, and state postconditions separate. Cover unsupported features, size limits, short buffers, allocation failure, and core stop behavior. |
| CONF-02 | An integrator can exercise deterministic invalid/unsupported requests, buffer boundaries, bounded-output pressure and controlled resource failures without relying on a real game to trigger them. `[VERIFIED: .planning/REQUIREMENTS.md:38]` | Extend the existing synthetic consumer tests with clean one-cause inputs, exact/short capacities, and fail-at-known-allocation cases; compare later output/state against a control. |
| REAL-01 | An integrator can run an exact publicly reproducible nesturbator pin through a thin adapter using its existing public C library and the libfuturo host/consumer path; synthetic-only success cannot satisfy this gate. `[VERIFIED: .planning/REQUIREMENTS.md:43]` | Extend the current pinned create/destroy probe into a public C consumer that loads a project-generated cartridge, supplies input, advances frames, consumes valid A/V, and closes the instance. |

</phase_requirements>

## Summary

The Phase 01 source pin and create/destroy probe are established, but the roadmap explicitly leaves cartridge load, frame execution, A/V conversion, and failed-load postconditions untested. The pinned public C API provides a synchronous frame call, two-port logical input, caller-owned output buffers, cumulative frame/tick counters, a palette table, and load-time validation/allocation semantics. The existing project already has C17, CMake/CTest, a canonical `./scripts/check.sh`, synthetic boundary tests, and a test allocator that deterministically fails selected allocations. `[CITED: docs/nesturbator-seams.md:45-57; .planning/ROADMAP.md:119-126; include/libfuturo/libfuturo.h:13-20; tests/synthetic_boundaries.c:24-32,216-292]`

**Primary recommendation:** add one frame-oriented real profile behind a libfuturo-owned adapter; keep nesturbator the only NES machine implementation. Make successful load the transaction boundary, preflight all host-side limits and allocations before entering the core, and publish outputs only for complete frames. Use an owned generated NROM fixture plus an independent literal oracle. Preserve the separate facts that the core's load API can refuse malformed or out-of-profile content under one upstream status, and that a JAM stop may have partial internal progress without valid frame outputs. `[CITED: pinned nesturbator header: load contract and frame contract; docs/nesturbator-seams.md:36-48; src/synthetic.c:91-104,242-334]`

Phase 02 should keep saves and restart durability out of its acceptance gate. The existing public memory-span/save seam belongs to Phase 03; Phase 02 may identify content/session metadata needed later, but must not imply durable save behavior. `[VERIFIED: .planning/ROADMAP.md:87-107; docs/nesturbator-seams.md:45-48]`

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| C consumer contract, profile limits, errors, ownership | Public SDK | C host | The SDK is the normative boundary; the host supplies bounded records and reads status/result fields. `[VERIFIED: include/libfuturo/libfuturo.h:11-20,61-105,142-152]` |
| Cartridge admission and effective profile | libfuturo-owned adapter | nesturbator public C API | The adapter owns public error mapping and preflight; the selected core owns final cartridge validation and machine configuration. `[CITED: pinned header:153-173,321-374]` |
| Input, frame advancement, video/audio | libfuturo-owned adapter | nesturbator core | The adapter translates the generic profile to the core's frame/input/output calls and converts native palette output. `[CITED: pinned header:188-289,423-476]` |
| Deterministic invalid/limit/failure scenarios | Synthetic core and test layer | Public C host | Synthetic cases make error classes deterministic without depending on game content or host OOM. `[VERIFIED: tests/synthetic_boundaries.c:24-32,334-464]` |
| Dependency identity and static link | CMake build | Public source repository | The build fetches and verifies the full source revision before adding its static target. `[VERIFIED: cmake/NesturbatorProbe.cmake:3-20,35-90; docs/nesturbator-seams.md:5-16]` |

No browser, UI, device, account, or database tier applies to this headless native slice. `[VERIFIED: AGENTS.md; .planning/ROADMAP.md:72-85]`

## Project Constraints (from AGENTS.md)

- Keep one canonical machine implementation and a thin libfuturo-owned adapter; do not add a second NES implementation or alter the sibling core. `[VERIFIED: AGENTS.md; .planning/REQUIREMENTS.md:41-46]`
- The accepted initial deployment links the selected trusted library into the host process. Do not claim isolation or crash containment from status codes; an in-process core can affect its host. `[VERIFIED: AGENTS.md; .planning/phases/01-executable-synthetic-session/01-SECURITY.md:18-20,29-32]`
- Keep device APIs, UI frameworks, and application configuration out of core semantics. Keep the public C surface experimental, opaque-owned, and serialized per instance. `[VERIFIED: AGENTS.md; .planning/phases/01-executable-synthetic-session/01-LEARNINGS.md:23-29]`
- State ownership, guest time, lifetimes, errors, numeric limits, and side effects. Keep persistent game saves, snapshots, and host durable revisions distinct. `[VERIFIED: AGENTS.md; docs/bootstrap/architecture.md:31-40,47-55]`
- Use generated/licensed test content; do not track commercial ROM/BIOS bytes, private saves, credentials, or raw protected data. Verify notices and rights before copying third-party code. `[VERIFIED: AGENTS.md; docs/bootstrap/verification.md:22-28]`
- Keep one canonical local verification entry point and have project CI invoke the same checks. Verify through the consumer boundary and include happy, error, boundary, and negative-control evidence. `[VERIFIED: AGENTS.md; .planning/WORKFLOW.md; docs/bootstrap/verification.md:5-18,30-41]`
- Do not modify nesturbator/muhtari or invoke their stopped CI, campaigns, or hardware work. The previous hosted libfuturo run authorization is spent; this research does not dispatch CI or renew it. `[VERIFIED: .planning/STATE.md:84-86; .planning/ROADMAP.md:27-38; current task scope]` — the state file says: `The one approved public macOS arm64 run succeeded and its allowance is spent; a later dispatch requires separate authorization.`
- Add no complex or unnecessary dependency. Any copied helper needs provenance, license, and maintenance ownership. `[VERIFIED: AGENTS.md; .planning/WORKFLOW.md]`

## Standard Stack

### Core

| Component | Version / pin | Purpose | Why standard for this phase |
|-----------|---------------|---------|-----------------------------|
| C | C17 | Public SDK and adapter | The project already sets C17 and keeps the public boundary C-compatible. `[VERIFIED: CMakeLists.txt:1-6]` — quote: `set(CMAKE_C_STANDARD 17)`. |
| CMake / CTest | Project minimum CMake 3.25; CMake 4.4.3 available locally | Build the adapter and run the canonical consumer tests | Already used by the repository and the pinned upstream CMake project; no second build/test system is needed. `[VERIFIED: CMakeLists.txt:1-9; local read-only version probe, 2026-10-31]` |
| nesturbator | Full source revision `2338608ab184f040620a30d17756f5e06a42d4e3` | The actual NES machine, statically linked | Selected and already built for the bounded Phase 01 lifecycle probe. Reuse its public C library rather than forking machine behavior. `[VERIFIED: cmake/NesturbatorProbe.cmake:3-20,86-94; .planning/ROADMAP.md:119-126]` |
| Plain C consumer tests | CTest | Independent session oracle and boundary scenarios | Existing tests use literal expected outputs, bounded C helpers, and a controlled allocator without adding a test framework. `[VERIFIED: CMakeLists.txt:16-21,56-84; tests/synthetic_boundaries.c:24-32,334-464]` |

### Supporting

| Component | Version / pin | Purpose | When to use |
|-----------|---------------|---------|-------------|
| Git / CMake FetchContent | Existing repository route | Acquire the pinned source into the build tree | Needed on a cold dependency configure; the current CMake gate validates origin, exact `HEAD`, and clean source state. `[VERIFIED: cmake/NesturbatorProbe.cmake:12-20,35-90]` |
| AddressSanitizer and UndefinedBehaviorSanitizer | Existing compiler/link options | Catch adapter memory errors during local validation | Preserve the existing project sanitizer route for the new targets. `[VERIFIED: CMakeLists.txt:101-113]` |
| Owned generated cartridge fixture | No external package | Exercise real load, input, frame, and A/V | Use a small C-owned generator/source and record the generated bytes/hash and recipe for Phase 03 reuse. `[CITED: pinned tests/ines.h:1-13 and tests/core/test_frame.c:44-65; docs/bootstrap/verification.md:22-28]` |

**Installation / registry check:** no npm, PyPI, or crates package is introduced. The core is a git source dependency already selected by the user; its exact origin and commit are verified by the current CMake file. Registry package-legitimacy checks do not identify this source dependency, so no registry verdict is claimed. Retain its MIT notice when redistributing the static library. `[VERIFIED: cmake/NesturbatorProbe.cmake:3-20,42-90; docs/nesturbator-seams.md:13-16]`

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|------------|-----------|----------|
| One frame per public advance | Let one call loop over several frames | Multi-frame calls need an audio batch and a policy for which video frame is published; the current public request carries one video output. One frame gives the clearest stop/output boundary and matches the upstream atomic call. `[CITED: include/libfuturo/libfuturo.h:73-105; pinned header:423-469]` |
| Convert native indexed/emphasis pixels to an explicit RGB byte layout | Expose the upstream 16-bit NES palette/emphasis values | RGB is directly consumable but costs a bounded conversion and defines channel order; raw pixels avoid conversion but make the libfuturo output format NES-specific. RGB24 with byte-wise channel extraction is the provisional planning selection; resolved planning decision 2 defines its bounded oracle and fallback rule. `[CITED: pinned header:209-218,220-289,471-476]` |
| Reuse existing CMake/CTest | Add a test framework or separate dependency manager | No demonstrated need; it adds maintenance and does not strengthen the public consumer boundary. `[VERIFIED: CMakeLists.txt:1-9,56-84; AGENTS.md]` |
| Keep upstream `ERR_CARTRIDGE` as one documented refused-content category | Add a duplicate iNES classifier to split malformed vs unsupported media | The public core intentionally combines malformed and out-of-profile media; duplicating parser rules risks disagreement. Prefer `LF_UNSUPPORTED` for explicit unsupported API/profile operations and document the core's refused-content detail. The selected phase contract does not require unsupported-board versus malformed-content detail; use the one documented refused-content category. `[CITED: pinned header:103-135,321-374; VERIFIED: include/libfuturo/libfuturo.h:13-20]` |

## Package Legitimacy Audit

The registry-specific gate does not apply to this git source dependency; source identity and rights are audited through the pinned public repository and the existing build check. No package-manager dependency is recommended. `[VERIFIED: cmake/NesturbatorProbe.cmake:3-20,42-90; docs/nesturbator-seams.md:13-16]`

| Package / input | Registry | Age | Downloads | Source repo | Verdict | Disposition |
|-----------------|----------|-----|-----------|-------------|---------|-------------|
| `szTheory/nesturbator` at `2338608ab184f040620a30d17756f5e06a42d4e3` | GitHub source, not npm/PyPI/crates | N/A | N/A | [szTheory/nesturbator](https://github.com/szTheory/nesturbator/tree/2338608ab184f040620a30d17756f5e06a42d4e3) | Registry audit N/A; exact public source pin and MIT notice are already recorded | Retain the exact source pin; preserve its license on redistribution. |

## Architecture Patterns

### System Architecture Diagram

```text
C host consumer
    |
    v
libfuturo public SDK (profile, limits, status, result validity)
    |
    v
libfuturo-owned nesturbator adapter
    |-- validate content/config/output bounds and checked extents
    |-- map logical input at the declared frame boundary
    |-- call one pinned public frame operation
    |-- convert native palette output and publish valid A/V metadata
    v
pinned nesturbator static C library
    |-- loaded generated cartridge
    |-- CPU/PPU/APU advances one frame
    +-- native pixels, mono PCM, cumulative frame/tick data

CTest consumer path:
    real adapter session -> independent literal oracle
    synthetic scenarios  -> errors, buffer pressure, allocation failure
```

The diagram is a data-flow view, not a promise that the adapter/core has been run in this phase. `[CITED: pinned header:188-289,321-374,423-476; VERIFIED: CMakeLists.txt:56-84]`

### Recommended Project Structure

Extend the current `src/`, `tests/`, and CMake/CTest layout. Keep the adapter in libfuturo-owned code and the generated cartridge builder in the test/consumer layer; do not include the upstream test helper. `[VERIFIED: CMakeLists.txt:50-84; docs/nesturbator-seams.md:31-48]`

```text
src/
├── synthetic.c                 # existing deterministic core
└── nesturbator_adapter.c       # new thin real-core mapping
tests/
├── synthetic_boundaries.c      # extend current deterministic failure coverage
├── nesturbator_session.c       # real public C consumer and literal oracle
└── generated_nrom.c            # project-owned fixture construction
```

### Pattern 1: Load as a transaction

**What:** Validate public records, profile configuration, content extent, and adapter-owned buffer sizes first. Allocate adapter state before entering the core. Call the upstream loader only after preflight; update active profile/content metadata, pending input, and counters only after successful core load. On refusal or allocation failure, return the documented status with the old adapter and core session still usable. `[CITED: pinned header:321-374; pinned src/cartridge.c:286-384; VERIFIED: src/synthetic.c:148-197]`

The upstream header's load declaration is `nesturbator_status nesturbator_load_cartridge(nesturbator *inst, const void *data, size_t size);` and its contract says rejected images leave the existing cartridge untouched. `[CITED: pinned header:367-374]` The implementation allocates/copies the candidate before replacing the previous cartridge, and the allocation failure path returns before replacement. `[CITED: pinned src/cartridge.c:286-384]`

The pinned `nesturbator_config` contains only `size`, `abi`, and `allocator`; it exposes no machine-option fields. `[CITED: pinned header:153-173]` Its cartridge-load contract also rejects images above `64 MiB` before allocating a cartridge. `[CITED: pinned header:367-374]` Treat that as the selected profile's maximum content extent and reject larger input as over-limit before calling the core, so a size error does not collapse into the upstream refused-cartridge status. Define the effective machine configuration as the profile the pinned core actually supports and reports; do not add caller knobs the core ignores. `[INFERENCE: pinned header:153-218,321-374]`

Use the instance's existing test allocator to inject one exact load allocation failure; do not simulate machine-wide OOM. The current synthetic boundary suite already fails selected allocator calls and checks owner clearing, cleanup counts, and no live allocations. `[VERIFIED: include/libfuturo/libfuturo.h:58-66; tests/synthetic_boundaries.c:24-32,216-292]`

### Pattern 2: One public request equals one complete frame

**What:** Use frame as the real profile's work unit and bound each public advance to one upstream frame call. Report actual completed frames separately from cumulative guest ticks; the core reports cumulative half-master-clock ticks on successful frames and permits instruction-boundary overshoot. Do not describe those ticks as a per-call delta or wall-time deadline. `[CITED: pinned header:244-289,423-469; docs/nesturbator-seams.md:38-41]`

Input is sampled at the start of the frame call. Set the two controller masks before each call and document that an input update cannot take effect inside the current frame. `[CITED: pinned header:188-195,423-439; pinned src/instance.c:131-150]`

**Output recommendation:** represent the first real video profile as RGB24 bytes with explicit R/G/B ordering, using the pinned core's public palette table. The public core emits 16-bit palette/emphasis indices; do not reinterpret a palette `uint32_t` as bytes because that would make byte order host-dependent. Publish explicit dimensions, stride, touched extent, pixel format, ownership, and validity. `[CITED: pinned header:209-218,220-289,471-476]` RGB24 is now the provisional planning selection under resolved planning decision 2; runtime suitability remains `[ASSUMED]` until its bounded oracle passes.

The core expects video pitch in pixels and has no capacity argument; the adapter must allocate/validate its complete native frame buffer. Audio capacity is in samples, not bytes; reserve the profile maximum of `799` samples for a frame because sample output alternates between the exact counts `798 or 799`. `[CITED: pinned header:220-289,423-469; pinned tests/core/test_frame.c:109-129]`

### Pattern 3: Publish only complete output

**What:** Validate host capacities before calling the core. Use fixed, bounded adapter scratch for the core's native frame/audio buffers, then convert/copy to the host buffers only when the core reports a complete frame. This prevents a core stop from leaving a partial frame that looks consumable. `[INFERENCE: pinned header:423-469; docs/bootstrap/architecture.md:37-40]`

On `NESTURBATOR_STOP_JAM`, the core may have advanced partway through a frame, latches the instance, does not write completed-frame output metadata, and says its video/audio buffers must not be read as results. Report a terminal stop reason, completed-frame progress only, and invalid A/V; do not invent exact partial tick progress. A successful later load may establish a fresh machine. `[CITED: pinned header:447-469; pinned src/frame.c:50-72; pinned src/cartridge.c:286-384]`

### Anti-Patterns to Avoid

- Treating the core's `NESTURBATOR_ERR_CARTRIDGE` as enough to distinguish malformed media from an unsupported board. The source intentionally groups those cases; preserve that fact in the public contract. `[CITED: pinned header:103-135,321-374]`
- Calling `run_frame` without loading content and counting its documented test pattern/silence as a real session. Require a successful content load and assert fixture identity before accepting the real-core path. `[CITED: pinned header:423-469]`
- Treating one successful frame as a proof of universal CPU/PPU accuracy, other boards, other target rows, or hardware behavior. Evidence is limited to this exact core/source/profile/consumer route. `[VERIFIED: .planning/REQUIREMENTS.md:41-46; .planning/ROADMAP.md:119-126]`
- Publishing raw partial output or a successful work count after a JAM stop. `[CITED: pinned header:447-469]`
- Copying `tests/ines.h` or depending on an upstream/private test path. The helper is test-only and is not installed; author a project-owned generated fixture with rights/provenance. `[CITED: pinned tests/ines.h:1-13; docs/nesturbator-seams.md:31-48]`
- Building upstream as top-level or invoking its tests/campaigns. Keep only the pinned library target in the libfuturo build. `[VERIFIED: cmake/NesturbatorProbe.cmake:86-94; .planning/STATE.md:76-82]`

## Don't Hand-Roll

| Problem | Don't build | Use instead | Why |
|---------|------------|-------------|-----|
| NES CPU/PPU/APU behavior | A second emulator or fork | Pinned nesturbator public C library | The project requires one canonical machine implementation. `[VERIFIED: AGENTS.md; .planning/REQUIREMENTS.md:43-46]` |
| Cartridge test content | A ROM download or copied upstream test fixture | Small project-owned generated NROM | Lawful, reproducible, and the recipe/hash can carry into the Phase 03 save fixture. `[CITED: pinned tests/ines.h:1-13; docs/bootstrap/verification.md:22-28]` |
| Full cartridge validator in the adapter | A parallel NES loader/parser | Core validation plus small public API/profile preflight | The core's own loader is authoritative; a duplicate parser can disagree on accepted formats. Use an extra classifier only if error semantics require unsupported-board distinction. `[CITED: pinned header:321-374]` |
| General fault injection system | A new generic framework | Existing allocator callback plus one bounded fail-next scenario | This already provides deterministic resource failure without relying on machine-wide memory pressure. `[VERIFIED: include/libfuturo/libfuturo.h:58-66; tests/synthetic_boundaries.c:24-32,267-292]` |
| Cross-core timing abstraction | Arbitrary-cycle scheduler | Frame unit for this selected profile; keep cumulative core ticks separately named | The upstream public call is atomic at frame granularity and instruction execution can cross the nominal boundary. `[CITED: pinned header:244-289,423-469]` |
| Test harness | New test framework | Existing CMake/CTest target registration and canonical script | The current test suite already exercises public C consumers and failure controls. `[VERIFIED: CMakeLists.txt:16-21,56-84; scripts/check.sh:186-225]` |

**Key insight:** keep the adapter thin but make its postconditions stronger than raw core statuses: status alone does not tell the host whether the prior machine survived, whether an output frame is valid, or whether guest execution stopped partway through a frame. `[INFERENCE: pinned header:321-374,423-469; .planning/REQUIREMENTS.md:21,26]`

## Common Pitfalls

### Pitfall 1: Conflating refused-content reasons

**What goes wrong:** A host claims it can distinguish invalid content from unsupported content even though the pinned core returns a single `NESTURBATOR_ERR_CARTRIDGE` for malformed or out-of-profile images. `[CITED: pinned header:103-135,321-374]`  
**Why:** The adapter cannot recover a reason that the upstream public status does not expose. `[CITED: pinned header:321-374]`  
**How to avoid:** Reserve `LF_UNSUPPORTED` for explicit unsupported API/profile operations and define a single refused-content outcome for the core status. If unsupported boards must be separately reported, add a bounded header classifier as an explicit contract decision and test it against the upstream loader. `[INFERENCE: pinned header:321-374; include/libfuturo/libfuturo.h:13-20]`  
**Warning signs:** Error strings claim a particular mapper/format cause without an independent public-source check.

### Pitfall 2: Failed load changes some adapter state

**What goes wrong:** The old cartridge survives upstream rejection but the adapter has already cleared input, reset public progress, changed its profile metadata, or replaced output storage. `[INFERENCE: pinned src/cartridge.c:286-384; CORE-03 wording]`  
**Why:** Upstream atomicity covers its cartridge/machine replacement, not adapter-owned fields. `[CITED: pinned header:321-374]`  
**How to avoid:** Do every adapter allocation/preflight first and commit adapter metadata only after `NESTURBATOR_OK`; test both malformed refusal and injected load allocation failure. Compare the later frame against an untouched reference session with the same prior input/history. `[INFERENCE: pinned src/cartridge.c:286-384; tests/synthetic_boundaries.c:334-464]`  
**Warning signs:** The failure test checks only the returned status or only a fresh instance, not the same prior usable session.

### Pitfall 3: Treating partial JAM output as a frame

**What goes wrong:** The adapter reports a full frame or reads partially written output after a stop. `[CITED: pinned header:447-469; pinned src/frame.c:50-72]`  
**Why:** The core may advance before detecting JAM, but output fields are not valid and its instance remains latched. `[CITED: pinned header:447-469]`  
**How to avoid:** Use bounded scratch and publish only on complete success; report a terminal stop and no complete frame for the failing call. Do not claim exact partial ticks where the API supplies none. `[INFERENCE: pinned header:447-469]`  
**Warning signs:** The test checks that the call returned but not `actual_units`, stop reason, A/V validity, and later-call behavior.

### Pitfall 4: Confusing pitch/capacity/sample units

**What goes wrong:** The adapter assumes a video pitch proves allocation size, uses bytes where the core expects pixels, or treats audio sample capacity as bytes. `[CITED: pinned header:220-289,423-469]`  
**Why:** The core's native video frame API takes pitch in pixels without a capacity parameter; audio capacity is a sample count. `[CITED: pinned header:220-289,423-469]`  
**How to avoid:** Check `(height - 1) * stride + row_bytes` with overflow guards; validate public byte extent and `799` audio samples before entering the core. The existing synthetic implementation has the checked-extent pattern. `[VERIFIED: src/synthetic.c:91-104; CITED: pinned header:220-289]`  
**Warning signs:** Unchecked `stride * height`, unchecked channel/sample multiplication, or no one-under capacity negative case. `[CITED: SEI CERT MEM35-C]`

### Pitfall 5: Treating cumulative ticks as delta or real time

**What goes wrong:** A host subtracts from the wrong prior value or treats guest ticks as elapsed wall time. `[CITED: pinned header:265-289; docs/nesturbator-seams.md:38-40]`  
**Why:** The successful call reports cumulative half-master-clock ticks and instruction-boundary overshoot, not a wall-clock deadline. `[CITED: pinned header:265-289]`  
**How to avoid:** Declare the public work unit as frame; label any extra tick counter cumulative and in half-master-clock ticks. Record only complete frames on JAM. `[INFERENCE: pinned header:244-289,447-469]`

### Pitfall 6: Making a synthetic pass look like real proof

**What goes wrong:** A host observes output but never loads the cartridge, or only runs the create/destroy probe. `[VERIFIED: tests/nesturbator_probe.c:24-44; docs/nesturbator-seams.md:52-57]`  
**How to avoid:** The required real consumer must prove successful load, input sampling, a completed frame, the declared A/V conversion/shape, timing fields, and close against the exact source revision. `[VERIFIED: .planning/ROADMAP.md:72-85; .planning/REQUIREMENTS.md:43-46]`

## Code Examples

Pinned upstream values referenced by the mapping below are quoted from the exact header: `NESTURBATOR_OK = 0`, `NESTURBATOR_ERR_ARGUMENT = 1`, `NESTURBATOR_ERR_STRUCT_SIZE = 2`, `NESTURBATOR_ERR_ABI = 3`, `NESTURBATOR_ERR_NO_MEMORY = 4`, `NESTURBATOR_ERR_BUFFER_TOO_SMALL = 5`, `NESTURBATOR_STOP_JAM = 6`, and `NESTURBATOR_ERR_CARTRIDGE = 7`. `[CITED: pinned header:103-135]` The existing public status values are `LF_OK = 0`, `LF_INVALID_ARGUMENT = 1`, `LF_UNSUPPORTED = 2`, `LF_LIMIT_EXCEEDED = 3`, `LF_BUFFER_TOO_SMALL = 4`, and `LF_RESOURCE_EXHAUSTED = 5`. `[VERIFIED: include/libfuturo/libfuturo.h:13-20]`

| Upstream / request result | Recommended public result | State/output effect |
|---------------------------|---------------------------|---------------------|
| Invalid pointer/record/ABI input | `LF_INVALID_ARGUMENT` | Reject before core entry; preserve session and output buffers. |
| `NESTURBATOR_ERR_CARTRIDGE` | `LF_INVALID_ARGUMENT`, with public detail saying the content is refused by this profile | Preserve the old cartridge/session. Do not claim whether the core rejected a malformed header or unsupported board; the upstream status does not say. |
| Recognized but unavailable SDK capability/profile option | `LF_UNSUPPORTED` | No machine mutation; synthetic tests can exercise this deterministically. |
| Content/work above a published profile limit | `LF_LIMIT_EXCEEDED` | Reject before allocation/core call; preserve session. |
| Insufficient video/audio capacity | `LF_BUFFER_TOO_SMALL` | Reject before guest work; leave host buffers untouched. |
| `NESTURBATOR_ERR_NO_MEMORY` | `LF_RESOURCE_EXHAUSTED` | Preserve prior core and adapter state; test through a controlled allocator. |
| `NESTURBATOR_STOP_JAM` | Accepted request with an explicit terminal stop reason, zero newly completed frames, and invalid A/V | Partial core state may have advanced, but the caller must not count a complete frame or consume partial outputs. |

This mapping uses the current public status vocabulary and does not pretend that the core reports a more specific cartridge failure than it does. Resolved planning decision 1 selects one refused-content category; CORE-08's distinct unsupported class is exercised by unavailable API/configuration requests without a second content classifier. `[INFERENCE: pinned header:103-135,321-374; include/libfuturo/libfuturo.h:13-20]`

### Commit adapter state only after core load succeeds

```c
/* Pseudocode: public input and adapter allocations have passed preflight. */
nesturbator_status core_status =
    nesturbator_load_cartridge(core, content, content_size);

if (core_status == NESTURBATOR_OK) {
    commit_active_profile_and_content_identity();
} else {
    preserve_previous_adapter_state();
}
```

The pinned public signature is `nesturbator_status nesturbator_load_cartridge(nesturbator *inst, const void *data, size_t size);`. `[CITED: pinned header:367-374]` The example is a sequencing sketch, not a declaration of new libfuturo function names.

### Publish a frame only when the core marks it complete

```c
nesturbator_status core_status = nesturbator_run_frame(core, &frame_io);

if (core_status == NESTURBATOR_OK) {
    convert_and_copy_staged_audio_video();
    mark_frame_outputs_valid();
} else if (core_status == NESTURBATOR_STOP_JAM) {
    discard_staged_audio_video();
    report_terminal_core_stop_without_a_completed_frame();
}
```

The pinned declaration is `nesturbator_status nesturbator_run_frame(nesturbator *inst, nesturbator_frame *io);`; the header says JAM output fields are not written and the output buffers are not results. `[CITED: pinned header:423-469]` The SDK's existing output fields `video_valid` and `audio_valid` are public and can express invalid output without requiring the consumer to infer it from stale buffer bytes. `[VERIFIED: include/libfuturo/libfuturo.h:83-105]`

## State of the Art

| Old approach | Current approach | When changed | Impact |
|--------------|------------------|--------------|--------|
| A create/destroy smoke test treated as real-core coverage | Load a generated cartridge and exercise the actual host consumer path | Phase 02 scope after Phase 01 | Builds and lifecycle prove source integration only; they do not prove cartridge, input, frame, A/V, time, or failure semantics. `[VERIFIED: docs/nesturbator-seams.md:45-57; .planning/ROADMAP.md:72-85]` |
| Assume upstream pixel layout is a host layout | Translate the palette/emphasis format to an explicitly named public format | This adapter | Avoids leaking an undocumented or endian-dependent pixel interpretation. `[CITED: pinned header:209-218,220-289,471-476]` |
| Treat any non-error result as a complete frame | Require complete-frame stop reason and valid output flags | This adapter | Prevents partial JAM progress from being counted as a successful A/V frame. `[CITED: pinned header:447-469; VERIFIED: include/libfuturo/libfuturo.h:83-105]` |

**Deprecated/outdated:** No upstream API deprecation was identified in this source-only review. Do not infer that a source pin proves runtime behavior, installed-consumer compatibility, save durability, other platform support, or game accuracy. `[VERIFIED: docs/nesturbator-seams.md:18-29,45-57]`

## Environment Availability

This is a native C/CMake phase with a cold FetchContent source acquisition path. The following are read-only version probes; no configure, build, test, or core launch was performed. `[VERIFIED: local read-only tool output, 2026-10-31]`

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| Apple Clang / host profile | C17 adapter and public consumer | Yes | Apple Clang 21.0.1; Darwin arm64 | The selected profile is macOS arm64; no other target is accepted by current canonical script. `[VERIFIED: local read-only probe; scripts/check.sh:7-24]` |
| `xcrun` / macOS SDK | Canonical local build selection | Not re-probed in this research | — | The canonical script requires `xcrun`; Phase 01 recorded an available SDK, but that is not a fresh Phase 02 probe. `[VERIFIED: scripts/check.sh:14-24; docs/nesturbator-seams.md:59-64]` |
| CMake / CTest | Build and local validation | Yes | 4.4.3 | Existing minimum is CMake 3.25; CTest ships with the CMake route. `[VERIFIED: local read-only probe; CMakeLists.txt:1-9]` |
| Git | Verify/fetch pinned source | Yes | 2.41.0 | No source override; a cold build needs the public repository fetch path. `[VERIFIED: local read-only probe; cmake/NesturbatorProbe.cmake:12-20,42-90]` |
| Public GitHub source fetch | Cold CMake FetchContent configuration | Not probed through `git` in this research | — | A previously populated cache is usable only after exact source origin/revision/cleanliness checks; otherwise network fetch is required. `[VERIFIED: cmake/NesturbatorProbe.cmake:12-20,35-90]` |
| Hosted GitHub Actions dispatch | Remote Phase 02 execution | Not authorized under the existing spent run allowance | — | Keep the route canonical and local; do not dispatch without a separate authorization. `[VERIFIED: .planning/STATE.md:84-86]` — `The one approved public macOS arm64 run succeeded and its allowance is spent; a later dispatch requires separate authorization.` |

## Validation Architecture

`workflow.nyquist_validation` is enabled; the exact config contains `"nyquist_validation": true`. `[VERIFIED: .planning/config.json:25]` Existing validation uses CMake/CTest and `./scripts/check.sh`, which currently covers synthetic consumers plus a nesturbator create/destroy probe; it does not load content or advance a real frame. `[VERIFIED: CMakeLists.txt:50-84; tests/nesturbator_probe.c:24-44; scripts/check.sh:171-225]`

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Existing CMake / CTest with C17 consumers |
| Config | `CMakeLists.txt` and `cmake/NesturbatorProbe.cmake` |
| Quick run | `./scripts/check.sh` after implementation; do not run during this research task |
| Full suite | Same canonical `./scripts/check.sh` route after implementation |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | Exists? |
|--------|----------|-----------|-------------------|---------|
| CORE-03 | Successful bounded content load; invalid/refused and injected allocation failure preserve prior usable session | Public consumer + state comparison | `./scripts/check.sh` | No real load case yet; add to required CTest route |
| CORE-08 | Distinct invalid/unsupported/limit/resource results; JAM not reported as a completed frame | Public consumer + synthetic boundaries | `./scripts/check.sh` | Synthetic boundary pattern exists; real stop case is absent |
| CONF-02 | Deterministic unsupported request, exact/short A/V capacity, output pressure, allocation failure | Synthetic public-boundary test | `./scripts/check.sh` | Existing invalid, limit, buffer, and allocator cases exist; extend with unsupported/output-pressure cases |
| REAL-01 | Exact-pin load/input/frame/A/V/time/close through public C host | Real adapter integration | `./scripts/check.sh` | No; current real target is create/destroy only |

### Sampling Rate

- Per task commit: run the smallest relevant CTest target during implementation.
- Per wave merge: run `./scripts/check.sh` locally; its canonical route uses a bounded configure/build and runs every required test.
- Phase gate: run the full local route after the final change and retain the hosted-CI stop; this research does not authorize a remote dispatch. `[VERIFIED: .planning/WORKFLOW.md; scripts/check.sh:134-225; .planning/STATE.md:76-82]`

### Wave 0 Gaps

- Add the real adapter and public consumer target; generate a small owned cartridge from source rather than adding a ROM binary.
- Add real load-failure comparisons and the required deterministic JAM/invalid-output case in the selected profile contract.
- Extend the synthetic required route for explicit unsupported and bounded-output pressure cases. Keep one independent oracle and a wrong-expected-value control for the real A/V assertion path.
- Make the new cases required in the same CMake/CTest and `./scripts/check.sh` route; do not create a second local/CI command.

## Security Domain

ASVS 5.0.0 is an application-security standard; only the validation/content controls map directly to this native phase. It is not a claim of ASVS certification for a C library. OWASP lists V2 as “Validation and Business Logic” and V5 as “File Handling”; V2 input validation and V5 content-size/type checks are relevant to bounded cartridge admission. `[CITED: https://asvs.owasp.org/downloads/; https://github.com/OWASP/ASVS/blob/master/5.0/docs_en/OWASP_Application_Security_Verification_Standard_5.0.0_en.flat.json]`

The configured ASVS level is 1, while OWASP's transaction requirement V2.3.3 is level 2. The Phase 02 failed-load atomicity requirement remains mandatory because CORE-03 requires it; do not describe that product control as satisfying the ASVS level-1 baseline. `[VERIFIED: .planning/config.json:50; .planning/REQUIREMENTS.md:21]` — verbatim config: `"security_asvs_level": 1,`. `[CITED: OWASP ASVS 5.0.0 V2.3.3, level 2]`

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Validation and Business Logic | Yes | Validate the documented structure/profile and size at the trusted native API boundary; verify a refused request cannot mutate the active session. `[CITED: OWASP ASVS 5.0 V2.2 and V2.3.3]` |
| V5 File Handling | Yes, narrowly | Bound the in-memory media size and validate content type/format before parsing; do not add path, upload, or host-file handling to the core API. `[CITED: OWASP ASVS 5.0 V5.2.1-V5.2.2]` |
| Web authentication/session/access-control/cryptography categories | No | The Phase 02 path is an in-process C API with no account, network service, web session, authorization, or cryptographic operation. `[VERIFIED: AGENTS.md; .planning/ROADMAP.md:72-85]` |

### Known Threat Patterns for Native C Adapter

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Truncated, malformed, or oversized cartridge extent | Tampering / DoS | Validate the caller-provided length and maximum before reading; rely on the pinned loader as final validator; assert refusal preserves prior state. The source uses one refused-content result, so do not invent a finer reason. `[CITED: pinned header:321-374]` |
| Stride, image extent, or sample-count overflow | Tampering / DoS | Checked `size_t` arithmetic before allocation or core entry; test `SIZE_MAX` stride and one-under capacities. CERT MEM35-C warns overflow/truncation can under-allocate and produce buffer overflow. `[VERIFIED: src/synthetic.c:91-104; CITED: https://cmu-sei.github.io/secure-coding-standards/sei-cert-c-coding-standard/rules/memory-management-mem/mem35-c/]` |
| Partial frame after JAM | Integrity / DoS | Keep native outputs staged; publish only when complete; surface terminal stop and invalid A/V flags. `[CITED: pinned header:447-469]` |
| Stale or borrowed core-owned pointer | Information disclosure / corruption | Do not retain core-owned output or save pointers across calls; copy at the adapter boundary and document lifetime. `[CITED: docs/nesturbator-seams.md:40-43]` |
| In-process core fault | DoS / corruption | Accepted trusted-core model; status mapping is not containment. `[VERIFIED: AGENTS.md; .planning/phases/01-executable-synthetic-session/01-SECURITY.md:18-20,29-32]` |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | A small project-owned generated NROM can be made to observe logical input through a deterministic video/audio result on this exact core pin. `[ASSUMED]` | Architecture / Validation | REAL-01 would fail to prove the promised input/A/V path; the cheapest decisive check is one local generated-fixture consumer on the public API. |
| A2 | RGB24 is the best first public output format for the headless consumer. `[ASSUMED]` | Standard Stack / Architecture | It is an early format contract and could require an API/profile change if the consumer or oracle needs raw palette-index semantics. Confirm RGB24 with the independent literal consumer before accepting the phase profile; compare raw 16-bit NES indices only under the fallback rule in resolved planning decision 2. |
| A3 | The existing allocator seam can deterministically fail an upstream load allocation when the adapter forwards it to nesturbator. `[ASSUMED]` | Load transaction / Validation | If the allocator cannot be forwarded or the load path has no controlled allocation point, CORE-03 needs a narrowly scoped adapter allocation fault instead, while still retaining the source-level upstream atomicity assertion. |

## Resolved Planning Decisions — Runtime Evidence Pending

All four planning questions are RESOLVED for execution. These are selected implementation choices and falsifiable experiments, not runtime findings. A1/A2/A3 and the plans' unclassified boundary assumptions remain unverified. No build, test, core run or hosted action was performed to resolve these choices.

1. **RESOLVED — Distinguish unavailable API/configuration requests from refused cartridge content.** Select `LF_UNSUPPORTED` for recognized unavailable capabilities/configuration requests and `LF_INVALID_ARGUMENT` for the single upstream refused-content category. The pinned core intentionally combines malformed and outside-profile images under `NESTURBATOR_ERR_CARTRIDGE`; do not add a second cartridge classifier. `[CITED: pinned header:103-135,321-374; VERIFIED: include/libfuturo/libfuturo.h:13-20]`
   - **Bounded experiment/oracle:** Plan 02-02 Task 1 adds required `nesturbator_load_failures` under `./scripts/check.sh`: one generated unsupported mapper, short header/truncated PRG/CHR and one unavailable configuration must produce the prescribed classes; subject/control continuation, metadata and caller canaries must match after each refusal. CTest timeout is 30 seconds.
   - **If it fails:** investigate status mapping/fixture/preflight defects and fix them while preserving the source-supported grouping. If the exact pin contradicts that contract, keep CORE-03/CORE-08 unverified and document the contradiction before changing any public guarantee; do not infer a finer cause from an error string.

2. **RESOLVED — Adopt RGB24 provisionally, with an explicit fallback rule.** Select byte-wise R/G/B extraction from the public numeric palette. This keeps the headless host output directly interpretable and avoids host-endian reinterpretation. The public 512-entry palette and native palette/emphasis indices support the choice at source level. `[CITED: pinned header:209-218,220-289,471-476]`
   - **Bounded experiment/oracle:** Plan 02-01 Task 1 prescribes original fixture inputs, expected pixel locations/RGB literals, PCM literals/counts and warmup offsets before collecting output. Limit each input case to at most 120 completed frames; `nesturbator_session` has a 30-second CTest timeout. Run through `./scripts/check.sh`. Expectations must come from fixture instructions and pinned public semantics, independently of the adapter converter. Plan 02-03's wrong-expected-byte control subsequently calibrates this same comparison.
   - **Decision rule if it fails:** first investigate generator, conversion and oracle defects; a mismatch alone does not overturn RGB24. Retain RGB24 when the independent oracle passes. Only if pinned public palette semantics cannot represent the required fixture result, while an independent raw-index oracle passes for the same bounded fixture/input sequence, replace the experimental format with explicitly named native `uint16_t` NES palette/emphasis indices in 0–511, two bytes per pixel. Reconcile public declarations, profile truths, all stride/extent/capacity assertions, docs and validation together and rerun the canonical route before acceptance. Do not retain two permanent formats. If neither representation proves the path, keep REAL-01 unverified and stop acceptance; no core substitution or weaker proof is authorized. A2 remains a runtime assumption until this rule has actual evidence.

3. **RESOLVED — Keep complete-frame work and successful cumulative ticks separate.** Select frames as work units, a one-frame positive call limit, and separately named cumulative half-master-clock ticks plus explicit validity. A JAM reports no newly completed frame and no valid current tick measurement; retain the last successful count only as history. The pinned API supplies no exact partial JAM tick delta. `[CITED: pinned header:244-289,447-469]`
   - **Bounded experiment/oracle:** Plan 02-01 Task 2 checks zero/one/two-frame admission, monotonic successful source-reported ticks and completed-frame counts; Plan 02-02 Task 2 checks a generated JAM after successful history, one repeated halted call, failed reload preservation and successful reload recovery. Both required CTest modes have 30-second timeouts and run through `./scripts/check.sh`; assertions require invalid current A/V/ticks and unchanged completed-frame history on JAM, without inventing an exact partial delta.
   - **If it fails:** fix translation/validity/fixture defects and rerun the affected canonical route. If public source semantics cannot support the selected fields, retain CORE-08 unverified and record the incompatibility before any contract revision. Near-lifetime counter maxima remain explicitly unqualified; source-level checked-addition review is still required.

4. **RESOLVED — Use original generated NROM with input-visible video and prescribed audio.** Select a project-owned C generator and literal oracle in `tests/nesturbator_session.c`, following the public-consumer harness in `tests/synthetic_session.c`. The initial fixture reads a controller bit to select a visible palette result and disables APU channels for a prescribed silence/count case. This proves logical input and described A/V without requiring input-dependent audio. Upstream generated-cartridge precedent supports feasibility; it is not copied or treated as a measured libfuturo result. `[CITED: pinned tests/ines.h:1-13; pinned tests/core/test_frame.c:44-65,109-129]`
   - **Bounded experiment/oracle:** Plan 02-01 Task 1 first exercises load/input/complete-frame/literal-pixel/PCM/count/close through the exact public pin, prescribing warmup and independent literals before running and allowing at most 120 completed frames per input case with the 30-second CTest timeout. Task 2 expands to both input ports and serialized instances; Plan 02-03 calibrates the wrong expected byte. Record generator inputs, original rights and reproducible identity recipe in Plan 02-02's seam/provenance documentation. All runs use `./scripts/check.sh` locally during authorized execution only.
   - **If it fails:** inspect the original instruction sequence, reset/NMI vectors, PPU/controller/APU initialization and adapter against pinned public semantics; repair the generated source or adapter, explain any revised literals independently before rerunning, and retain the same runtime bound. If the required path cannot be established, leave REAL-01 unverified and stop acceptance. Do not bless observed output, substitute a no-content pattern or copy upstream helpers. A1 remains unverified until the consumer proves it.

## Cheapest Decisive Experiments

1. Extend the CTest route with a C consumer that loads one generated supported cartridge through the exact public pin, supplies one logical input before each frame, and checks load identity, frame progress, stop reason, output shape, palette conversion, and sample count against independent literals.
2. In the same consumer, create subject/control sessions with identical prior history; attempt malformed/refused load and one injected load allocation failure on the subject; then compare the next successful frame and result fields. Also assert caller output canaries and adapter metadata remain unchanged on preflight refusal.
3. Exercise one generated JAM cartridge to prove the adapter reports a terminal stop and invalid output rather than a complete frame; the selected Plan 02-02 contract requires this evidence and its repeated-stop/reload-recovery cases.
4. Extend the synthetic public-boundary tests to request a known unsupported capability, exceed content/work bounds, request exact and one-under video/audio capacities, and fail a controlled allocation. Each case should assert status, result validity, caller-buffer effects, and unchanged follow-up state where the operation is specified as atomic.
5. Use `./scripts/check.sh` locally after code changes. Do not run a build/test/core now, trigger GitHub Actions, or invoke upstream CI/campaigns; the hosted authorization is already spent. `[VERIFIED: current task scope; .planning/STATE.md:76-82]`

## Sources

### Primary (official or project source)

- Nesturbator exact public header at the accepted commit: [include/nesturbator.h](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h) — statuses, config, input, frame, load, palette, and buffer contracts.
- Nesturbator exact implementation: [cartridge.c](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/cartridge.c), [frame.c](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/frame.c), and [instance.c](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/instance.c) — load replacement, frame stop, allocator and input behavior.
- Nesturbator pinned test sources: [ines.h](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/tests/ines.h) and [test_frame.c](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/tests/core/test_frame.c) — authored fixture/test precedent, not included or executed.
- OWASP [ASVS 5.0.0 downloads](https://asvs.owasp.org/downloads/) and [5.0.0 requirement index](https://github.com/OWASP/ASVS/blob/master/5.0/docs_en/OWASP_Application_Security_Verification_Standard_5.0.0_en.flat.json) — V2 validation/business logic and V5 file handling controls.
- SEI CERT C [MEM35-C](https://cmu-sei.github.io/secure-coding-standards/sei-cert-c-coding-standard/rules/memory-management-mem/mem35-c/) — allocation size range and overflow risk.

### Project Sources

- `AGENTS.md`, `.planning/WORKFLOW.md`, `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md`, `.planning/STATE.md`, `.planning/config.json`.
- `include/libfuturo/libfuturo.h`, `src/synthetic.c`, `tests/synthetic_boundaries.c`, `tests/nesturbator_probe.c`, `CMakeLists.txt`, `cmake/NesturbatorProbe.cmake`, `scripts/check.sh`.
- `docs/nesturbator-seams.md`, `docs/bootstrap/architecture.md`, `docs/bootstrap/verification.md`, `.planning/phases/01-executable-synthetic-session/01-LEARNINGS.md`, and `.planning/phases/01-executable-synthetic-session/01-SECURITY.md`.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH for current project configuration and local availability; no Phase 02 session was run.
- Architecture: MEDIUM-HIGH for upstream API/source behavior; adapter mapping and the provisionally selected RGB24 format still need a local consumer under the resolved planning decisions.
- Failure semantics: MEDIUM-HIGH for source-level load/frame guarantees; CORE-03 must still be demonstrated through the same public session.
- Security: MEDIUM; official native-C and OWASP guidance plus existing project controls were reviewed, but no Phase 02 code was tested.

**Research date:** 2026-10-31  
**Valid until:** 2026-11-30 for the fixed core pin and architecture; recheck the local profile/toolchain and upstream license/source identity at execution.

## RESEARCH COMPLETE
