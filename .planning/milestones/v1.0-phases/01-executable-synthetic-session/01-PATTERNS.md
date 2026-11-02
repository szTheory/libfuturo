# Phase 01: Executable Synthetic Session - Pattern Map

**Mapped:** 2026-10-31  
**Files analyzed:** 11 implementation/configuration/documentation work items (several target filenames remain unspecified upstream)  
**Analogs found:** 0 / 11

## Repository Finding

This is a greenfield repository. The tracked tree and source-file search contain no C implementation, build configuration, test harness, verification script, or CI workflow. There is no local code pattern to copy.

`01-CONTEXT.md` and `01-RESEARCH.md` describe accepted behavior and propose a directory layout; they are planning guidance, not code analogs. Bootstrap and retained research documents are likewise semantic guidance only. No code excerpts are available or appropriate to reproduce here. The filename placeholders below make the inferred work visible without claiming the upstream artifacts selected those names.

## File Classification

| New/Modified File or Work Item | Role | Data Flow | Closest Analog | Match Quality |
|-------------------------------|------|-----------|----------------|---------------|
| `CMakeLists.txt` | config | batch | None | no analog |
| `include/libfuturo/<public-header>.h` | component (public contract) | request-response | None | no analog |
| `src/<sdk-implementation>.c` | service | request-response | None | no analog |
| `src/<synthetic-core>.c` | model | request-response / transform | None | no analog |
| `examples/synthetic/<host>.c` | controller (C consumer) | request-response | None | no analog |
| `tests/<session-test>.c` | test | request-response | None | no analog |
| `tests/<literal-oracle>.c` | test | transform (literal fixture/oracle) | None | no analog |
| `tests/<nesturbator-probe>.c` | test / probe consumer | request-response | None | no analog |
| `scripts/check.sh` | utility | batch | None | no analog |
| `.github/workflows/<native-ci>.yml` | config | event-driven | None | no analog |
| Experimental status and compatibility note (destination TBD) | documentation | static artifact | None | no analog |

The phase documents name `scripts/check.sh` directly and propose the `include/libfuturo/`, `src/`, `examples/synthetic/`, `tests/`, and `.github/workflows/` areas. Individual source, test, workflow, and documentation filenames are not settled. The root CMake file and separate SDK/core/test translation units are inferred from the CMake/CTest and responsibility descriptions; the planner may consolidate files while preserving the required boundaries.

## Pattern Assignments

### `CMakeLists.txt` (config, batch)

**Analog:** None. There is no existing build configuration.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Use C17 and CMake/CTest. The pinned nesturbator source requires CMake 3.25 or newer. Fetch only the public full-SHA pin `2338608ab184f040620a30d17756f5e06a42d4e3`, link its `nesturbator::nesturbator` library target, and keep the upstream project embedded so its runner, libretro target, tools, tests, and release packaging are not built. The probe may establish build/link and optionally create/query/destroy; it must not load a cartridge or run frames. See `01-RESEARCH.md` sections “Standard Stack,” “Nesturbator Source Review: Pin and Seams,” and “Validation Architecture.”

### `include/libfuturo/<public-header>.h` (component, request-response)

**Analog:** None. No SDK declaration or header exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Expose an experimental C-compatible public contract with opaque owned instances and serialized calls per instance. Make profile identity, capabilities, limits, guest-time unit, input sampling point, output format/extent, ownership, lifetimes, errors, and stop/progress results explicit. Do not promise a stable plugin ABI, isolation, universal compatibility, universal frame/cycle precision, or wall-time guarantees. See `01-CONTEXT.md` decisions D-04 through D-07.

### `src/<sdk-implementation>.c` (service, request-response)

**Analog:** None. No SDK implementation or native library target exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Keep the public host boundary thin and validate invalid or undersized output requests before guest work begins. Preserve guest state/progress for rejected preflight requests; when a permitted operation can stop after work starts, return actual progress and its stop reason. Use explicit bounded host-owned buffers rather than retaining core-owned output or save pointers. See `01-CONTEXT.md` decisions D-05 through D-07 and `01-RESEARCH.md` “API mapping” / “Common Pitfalls.”

### `src/<synthetic-core>.c` (model, request-response / transform)

**Analog:** None. No core implementation exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Implement only the deterministic synthetic profile needed to exercise identity/capabilities/limits, lifecycle and cleanup, logical input, named guest-time progress, bounded software audio/video, and prescribed in-memory media results. Keep profile time and data formats local to this profile. The synthetic profile establishes the public contract; it does not establish real-core, durable-save, installed-package, browser, or UI support. See `01-CONTEXT.md` “Phase Boundary” and decisions D-05, D-06, D-08, and D-10.

### `examples/synthetic/<host>.c` (controller / public C consumer, request-response)

**Analog:** None. No public consumer example exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Compile against public SDK declarations and drive one small deterministic session. Check identity, capabilities, limits, owned lifecycle, input ordering, actual guest progress/stop reason, interpretable audio/video, and in-memory persistent-media output. Keep expectations independent from the implementation routine. This host is the intended consumer-boundary proof; it must not include private implementation headers. See `01-CONTEXT.md` decisions D-08 and D-12 and `01-RESEARCH.md` “Architectural Responsibility Map” / “Generated Fixture and Independent Oracle.”

### `tests/<session-test>.c` (test, request-response)

**Analog:** None. No test code or harness exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Use plain C assertions registered with CTest, without a separate test framework. Cover the public consumer's happy path, an invalid request, exact-capacity success and undersized-buffer rejection with no guest progress, plus cleanup after controlled partial initialization failure. Include one deliberately incorrect expected value and show that the consequential assertion fails. See `01-CONTEXT.md` decisions D-08, D-09, and D-11 and `01-RESEARCH.md` “Validation Architecture.”

### `tests/<literal-oracle>.c` (test, transform)

**Analog:** None. No fixture or oracle files exist.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Keep expected input/progress/stop/audio/video/media values as project-owned literals in a test-owned table or translation unit, separate from the routine that produces results. Generate any fixture from recorded inputs and avoid ROM/BIOS bytes. Do not compute expected values through the implementation under test. See `01-CONTEXT.md` decision D-08 and `01-RESEARCH.md` “Pattern: Independent oracle” / “Generated Fixture and Independent Oracle.”

### `tests/<nesturbator-probe>.c` (test / probe consumer, request-response)

**Analog:** None. No local external-core probe exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Keep this a bounded feasibility probe for the declared public pin and required static library target. A compile/link check, optionally followed by create/query/destroy, is in scope. Do not load a cartridge, run a frame, claim runtime/session compatibility, change the nesturbator repository, or invoke its tests or stopped campaigns. Record an unavailable public pin or API blocker promptly. See `01-CONTEXT.md` “Phase Boundary” and discretion item and `01-RESEARCH.md` “Nesturbator Source Review: Pin and Seams.”

### `scripts/check.sh` (utility, batch)

**Analog:** None. No canonical verification script exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Provide one canonical local command that configures the selected macOS arm64 profile, builds the public C consumer and probe targets, and runs CTest. CI should invoke that same command. Keep synthetic session results distinct from the bounded core build/link/create/destroy result. The command is proposed, not implemented or run. See `01-CONTEXT.md` decision D-02 and `01-RESEARCH.md` “Validation Architecture.”

### `.github/workflows/<native-ci>.yml` (config, event-driven)

**Analog:** None. No workflow or CI configuration exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Qualify only the selected macOS arm64 profile and invoke the canonical check script. Research recommends a standard `macos-15` GitHub runner; runner/toolchain pinning and hosted cost remain planning decisions requiring actual provider/account evidence before activation. Do not imply Linux or other platform qualification. No remote repository or workflow has been created. See `01-CONTEXT.md` decisions D-01 through D-03 and `01-RESEARCH.md` “CI Provider, Runner and Cost.”

### Experimental status and compatibility note (destination TBD; documentation)

**Analog:** None. No public product documentation or compatibility statement exists.

**Source excerpt:** None available.

**Planning guidance, not a code analog:** Make the experimental status and compatibility axes clear without asserting stable ABI, broad compatibility, isolation, or unqualified platform support. SPEC-02 is mapped to documentation review in `01-RESEARCH.md` “Phase Requirements → Test Map,” but neither CONTEXT nor RESEARCH selects a target path. The planner should choose whether this belongs in the public header, a README, or a dedicated document.

## Shared Patterns

There are no shared implementation patterns to copy. Apply these accepted semantic constraints across the new files that own them:

- **Ownership and errors:** Opaque owned instances; serialized per-instance calls; explicit cleanup after partial initialization; validate request and buffer bounds before guest work.
- **Guest progress and data:** Preserve profile-specific guest-time units and sampling points; report actual progress and stop reason; attach explicit format, extent, and lifetime metadata to bounded host-owned outputs.
- **Independent proof:** Keep test expectations as literals separate from result-producing code; include a consequential wrong-value control and focused invalid/boundary cases.
- **Scope:** The synthetic host is the phase's end-to-end public-consumer proof. The real-core work is only the pinned library build/link/create/destroy feasibility probe. No real cartridge/frame session, durable persistence, installed relocation, UI, or claims for other platform rows belong in this phase.

These are accepted decisions from `01-CONTEXT.md` and semantic recommendations in `01-RESEARCH.md`; they are not discovered code patterns.

## No Analog Found

All 11 work items in “File Classification” have no close source-code analog. The repository contains no implementation/build/test/CI paths to inspect. Planning and bootstrap documents, plus the upstream research excerpts, were excluded as code analogs per the phase task's greenfield constraint.

## Metadata

**Analog search scope:** Tracked repository tree and implementation/build/test/CI file candidates.  
**Files scanned:** No local implementation analogs found; the phase's proposed target areas were classified from CONTEXT.md and RESEARCH.md.  
**Pattern extraction date:** 2026-10-31
