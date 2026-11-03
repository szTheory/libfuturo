# Phase 5: Installed Muhtari Session — Research

**Researched:** 2026-11-02  
**Domain:** Experimental C API, Atari 7800 core integration, CMake package export, installed-consumer verification  
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

## Decisions

### Muhtari profile and input
- **D-01:** Support the same one-button digital joystick on both Muhtari ports. Advertise input mask 0xF1F1: bit 0 is Button 1; bits 4-7 are Up, Down, Left, Right for port 0; the same controls offset by 8 for port 1. Document the mapping and reject unused bits. This covers two-port logical input without adding a typed input API or claiming other controller devices.
- **D-02:** Use the extended Muhtari input packet. Keep profile sampling at advance start: the initial packet applies before the first fast-boot opcode and later input is latched at the VBLANK start for each steady-state advance. Report the submitted mask consistently in the public result.
- **D-03:** Report 39,375,000/656,711 frames per second as the NTSC profile's steady-state cadence. Advertise 320x242 one-byte INDEX8 video, mono native S16 audio at 48,000 Hz, and a maximum of 801 samples per call. Explicitly mark snapshots and other unsupported capabilities as unsupported.

### Guest progress and startup output
- **D-04:** Preserve Muhtari's startup behavior. The first successful advance after load is a partial interval of 8,190 ticks and 54 audio samples; steady advances are 119,402 ticks and 800 or 801 samples. The first video image is partial and unscanned rows are zero-filled.
- **D-05:** Treat cumulative frame advances as guest-work progress, not uniform elapsed time. Document the first-call exception beside the steady-state cadence and clarify public frame-unit wording so it does not imply identical duration for every advance. Do not add a generic tick-duration field for this frame-based proof.

### Test content and independent evidence
- **D-06:** The pinned upstream battery diagnostic is for Phase 6 persistence; it does not read joystick state or write audio registers, so it cannot be the only Phase 5 fixture. Add a tiny project-owned deterministic diagnostic that makes both port inputs observable and produces index pixels and non-silent audio with independently authored expected values.
- **D-07:** Keep fixture generation and provenance separate from expected output values. Record fixture source, generator/tool identity when used, artifact digest, license, and exact dependency pins. Avoid adding runtime dependencies or a general-purpose assembler to the normal SDK dependency surface; use the least-complex reproducible fixture-generation path.
- **D-08:** Test a refused load through the public consumer and compare the active session's subsequent behavior with its expected continuation. Preserve buffer-boundary checks and independent indexed/audio assertions.

### Indexed video and presentation
- **D-09:** Add explicit INDEX8 semantics and pass Muhtari's raw color-number bytes through unchanged. Never label them RGB or grayscale and do not convert them.
- **D-10:** Defer palette lookup and presentation policy until a native or browser rendering consumer is scoped. The pinned core's installed public API provides the index buffer but not its separate host palette helper; the helper's table has additional provenance and notice requirements.

### Dependency and installed package
- **D-11:** Keep Muhtari optional to the base installed SDK, defaulting off. Build a Muhtari-enabled package for this proof and export its dependency explicitly. The pinned upstream CMake source may not install/export its package when included as a subproject, so libfuturo must own the needed install/export surface or use a separately installed declared dependency.
- **D-12:** Pin the public Muhtari repository at full commit d5fd241e3f4d701d73867cc2e465c56a6fe6793d as the current candidate and verify it through the installed consumer. Validate repository origin, exact revision, clean source and artifact identity; do not use a local sibling checkout or source override. Do not call this source qualified until the local consumer route passes.
- **D-13:** Pin the owned MIT battery diagnostic separately at commit 4642ded6d026f456acf798a43efb081b76987018 with manifest SHA-256 10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4. It is a Phase 6 progress fixture, not evidence of joystick response.

## The agent's Discretion
Choose exact C field names/layout, profile identifier, optional CMake target/option names, and the smallest maintainable fixture generator. Keep the public contract experimental, preserve the trusted in-process model, and avoid adding a production/runtime dependency. If packaging evidence forces a different opt-in layout, preserve the default dependency boundary and relocated-consumer proof.

## Deferred Ideas

### Reviewed Todos
None matched Phase 5.

Defer palette/display APIs until a renderer is selected; also defer player UI, native/browser qualification, snapshots, other regions/devices, broader compatibility, stable API/ABI promises, hosted runs, hardware, publication and release work. These are outside the approved v1.1 Phase 5 boundary or retain their existing promotion triggers.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| CORE-09 | A host can query the selected profile's exact rational frame cadence, indexed 8-bit color-number video format and geometry, supported input and sampling semantics, audio format and bounds, and applicable limits; unsupported capabilities are explicit. | Muhtari's pinned public info and input APIs expose the required source values; the current libfuturo format enum has no INDEX8 value, so the contract/profile and tests need an aligned extension. |
| REAL-03 | An integrator can create and load the selected NTSC digital-joystick Muhtari profile through the public C API using an exact reproducible public source pin and a permitted owned fixture; a refused load preserves the prior usable session. | The core pin is confirmed as a public commit but remains unbuilt; its API validates the image before installation and documents refusal preserving the running session. The actual fixture and continuation must be proven through the installed consumer. |
| CORE-10 | A host can submit joystick state at the documented sample point, advance bounded frame work, and verify reported progress plus indexed video and audio results against independent expected values within declared buffer bounds. | The source documents initial and steady sampling/timing; a project-owned input-observable diagnostic and separated oracle are still required. Existing libfuturo C calls support bounded frame work and caller-owned output buffers. |
| CONS-03 | A separate relocated consumer can build and run the Muhtari proof using installed public artifacts and declared dependencies without source-tree or sibling-checkout paths. | The current relocation consumer already proves installed target resolution and original-path blocking. Muhtari's embedded CMake path skips its own install/export step, so packaging must explicitly export the opted-in target or declare a separate installed dependency. |
</phase_requirements>

## Summary

Phase 5 should lead with one installed-consumer tracer that settles the exact Muhtari pin, optional package wiring, and the owned diagnostic's end-to-end behavior. The current candidate source is public and source-inspected at commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` (version 0.10.0, API 7), but it has not been built or run through libfuturo. This research does not qualify the core or fixture. [VERIFIED: pinned GitHub source and commit API, [version.txt](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/version.txt), [muhtari.h](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L1-L8), [commit](https://github.com/szTheory/muhtari/commit/d5fd241e3f4d701d73867cc2e465c56a6fe6793d)]

The immediate package risk is known: the pinned Muhtari CMake project returns early when used as a subproject, before its own `install()` and `install(EXPORT)` package block. Keep the current exact-source acquisition and provenance pattern, but have libfuturo own the Muhtari-enabled install/export path (recommended for the existing single-prefix relocation proof), or use a separately installed dependency if the proof shows that is simpler without weakening pin and artifact identity. [VERIFIED: [Muhtari CMakeLists.txt](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt#L97-L140); local acquisition pattern: [NesturbatorProbe.cmake](../../../cmake/NesturbatorProbe.cmake#L1-L93)]

The main implementation uncertainty is whether a very small original 7800 diagnostic can make both ports' sampled input observable through output bytes while also generating independently checkable indexed video and non-silent PCM. The public libfuturo header has no guest-memory inspection call, and the result's submitted-mask echo does not by itself prove that the guest read the selected ports. Settle this in the first tracer task with a project-owned C-generated fixture and a separate literal/value oracle; only add a fixture-generation tool if that smallest route proves insufficient. This is an implementation experiment within the approved phase, not a request to reopen product scope. [INFERENCE from [libfuturo.h](../../../include/libfuturo/libfuturo.h#L183-L218), [input contract](../../../docs/contract.md#L65-L83), and locked D-02/D-06]

**Primary recommendation:** build a default-off Muhtari adapter from the exact public commit, own the enabled package export in libfuturo, then prove behavior from the relocated public consumer using one generated diagnostic, independent expected values, load-refusal continuation, output canaries, and a comparator negative control. [RECOMMENDATION based on CONTEXT.md, ROADMAP.md and the source findings above]

No Phase 5 implementation or test was run during this research. Current local tool availability was inspected only: Darwin/arm64, CMake 4.4.3, Apple Clang 21.0.1, `xcrun`, `ctest`, and `ninja` are present. The project's local verification script currently requires Darwin/arm64 and xcrun. [VERIFIED: command probe in this session; [scripts/check.sh](../../../scripts/check.sh#L8-L25)]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|--------------|----------------|-----------|
| Profile metadata, INDEX8 semantics, logical input and frame-unit wording | Public C contract and profile table | Profile documentation and conformance consumer | Hosts need stable, queryable meaning at the public boundary; core details stay behind a profile. |
| Muhtari state ownership, load mapping and frame outputs | Thin Muhtari C adapter | Existing session dispatcher | One core implementation stays canonical upstream; libfuturo maps its public calls and postconditions. |
| Pinned source acquisition and optional installed dependency | CMake configure/package layer | Relocated consumer | Build identity and package references must survive prefix movement without source/build paths. |
| Input/A/V behavior and failure evidence | Installed public consumer | Required CTest routes | Source-level unit assertions alone do not establish the shipped package boundary. |

### System Flow

```text
relocated host consumer
  -> installed libfuturo C package
     -> profile/session dispatcher
        -> thin Muhtari adapter
           -> pinned Muhtari static archive
  <- frame progress + raw INDEX8 bytes + mono S16 samples
```

Do not add a palette renderer, UI, player host, browser path, snapshot route, or direct core-memory escape to this phase. [VERIFIED: locked D-03/D-09/D-10 and `05-CONTEXT.md` scope; package ownership follows the source and local consumer constraints above]

## Project Constraints (from AGENTS.md)

- Keep the initial deployment linked in-process with selected trusted core libraries; this is not a sandbox or crash-isolation boundary. [VERIFIED: [AGENTS.md](../../../AGENTS.md), Product and architecture]
- Keep one canonical Muhtari machine implementation upstream and a thin libfuturo-owned adapter; do not implement a second machine or core. [VERIFIED: AGENTS.md and D-11]
- Do not edit or operate sibling repositories, upstream workflows, hosted CI, hardware, publication, or release paths; no such action is authorized by this phase. [VERIFIED: [STATE.md](../../STATE.md#L143-L148) and `05-CONTEXT.md` Phase Boundary]
- Use project-owned lawful generated diagnostic content. Keep generator, source/provenance record, digest, license, dependency pin, and output oracle distinct; do not include commercial ROMs, BIOS bytes, or raw saves. [VERIFIED: AGENTS.md and D-06/D-07]
- Keep the public API experimental and dependency surface small. Do not introduce a general-purpose assembler or production/runtime dependency without evidence that the simpler fixture path cannot meet the phase objective. [VERIFIED: AGENTS.md and D-07]
- Keep persistent saves, machine snapshots, and host durable revisions separate. Phase 5 does not add save recovery or snapshots; Muhtari's snapshot capability must be reported unsupported. [VERIFIED: AGENTS.md, D-03 and Phase 6 scope]
- Run the canonical local route after implementation changes; this phase's roadmap names `./scripts/check.sh`. Do not treat a hosted run as a substitute or trigger one. [VERIFIED: [ROADMAP.md](../../ROADMAP.md), Phase 5 execution seams; STATE.md preserved CI stop]

## Standard Stack

### Core

| Component | Version / pin | Purpose | Why this choice |
|-----------|---------------|---------|-----------------|
| C | C17 | Public API and thin adapter | The existing project and pinned core are C libraries. The local project source says `set(CMAKE_C_STANDARD 17)` and `set(CMAKE_C_STANDARD_REQUIRED ON)` in [CMakeLists.txt](../../../CMakeLists.txt#L1-L8). The pinned upstream source also configures C17 and exposes a static library. |
| CMake / CTest | Minimum 3.25; local CMake 4.4.3 | Configure exact source pin, produce installed package, register required checks | The current project already owns CMake acquisition, package export, CTest manifests, and relocated-consumer checks. [VERIFIED: local [CMakeLists.txt](../../../CMakeLists.txt#L1-L14), [scripts/check.sh](../../../scripts/check.sh#L184-L245), and environment probe] |
| Muhtari | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, version 0.10.0 | Selected Atari 7800 implementation | Exact public pin selected in context; source is still a candidate until installed-consumer execution passes. Its `CMakeLists.txt` creates `muhtari` as `STATIC` and alias `muhtari::muhtari`; its source-tree embedding guide names C17. [VERIFIED: [CMakeLists.txt](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt#L14-L20) and [L75-L110]; [embedding.md](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L1-L8)] |

### Supporting

| Component | Version / pin | Purpose | Use |
|-----------|---------------|---------|-----|
| CMake FetchContent | Existing project pattern | Acquire Muhtari into the build tree and reject alternate local source paths | Mirror the existing exact-pin checks for origin, full revision, clean source and artifact identity before adding the subdirectory. [VERIFIED: [NesturbatorProbe.cmake](../../../cmake/NesturbatorProbe.cmake#L1-L93)] |
| CTest | Installed with current CMake toolchain | Register source, adapter, conformance, installed consumer, refusal and oracle-control checks | Extend the exact required-test/target/result inventories; keep `./scripts/check.sh` canonical. [VERIFIED: [scripts/check.sh](../../../scripts/check.sh#L197-L293)] |
| Project-owned C diagnostic and oracle | No external package | Make the two logical ports observable, exercise index pixels and sound, and compare to independent expectations | Prefer a small C fixture builder or fixed original byte definition generated under the build tree; keep expected observations in a different file. The exact fixture shape is not yet proven. [RECOMMENDATION; existing separation pattern: [installed consumer](../../../tests/installed-consumer/CMakeLists.txt#L96-L123), [fixture](../../../tests/nesturbator_save_fixture.h#L18-L67), [oracle](../../../tests/nesturbator_save_oracle.h#L8-L25)] |

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|------------|-----------|----------|
| Libfuturo-owned Muhtari export in one moved prefix | A separately installed Muhtari CMake package | Separate install is a supported possibility in D-11, but requires another declared prefix and identity check in the consumer. The single-prefix route aligns better with the existing relocation harness; use the separate package only if integration evidence shows it is simpler and equally relocatable. |
| Small project-owned C fixture | General-purpose 6502 assembler or copied upstream diagnostics | An assembler may simplify authoring but adds a tool dependency and does not remove the need for an independent oracle. The context directs the smallest reproducible path and forbids using the Phase 6 battery diagnostic as the only Phase 5 fixture. |
| Raw indexed color-number bytes | Palette lookup / RGB conversion | Conversion would violate D-09 and pull in host presentation plus additional palette provenance/notice requirements. Defer it as D-10 specifies. |

**Package legitimacy:** No registry package is proposed. The only new core dependency is the exact public source pin above; carry the upstream MIT license and its third-party notices with any installed copied artifacts, as required by the project licensing rules. [VERIFIED: pinned [LICENSE](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/LICENSE) and [THIRD-PARTY-NOTICES.md](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/THIRD-PARTY-NOTICES.md)]

## Architecture Patterns

### Recommended Boundary

The public Muhtari header is C-compatible and versioned. The pinned header declares the `muhtari` opaque instance, allocator callbacks, `muhtari_info`, `muhtari_frame`, `muhtari_media`, and extended input records; embedding documentation says the core uses caller-provided allocation and that frame execution allocates nothing. Keep those details inside one `src/` adapter; expose libfuturo's existing profile, input, load, advance, capability, and output records to consumers. [VERIFIED: [muhtari.h](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L11-L65), [embedding.md](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L92-L109), and local [libfuturo.h](../../../include/libfuturo/libfuturo.h#L150-L218)]

The profile needs an explicit indexed format while preserving old profiles. The local enum currently contains the exact lines `LF_VIDEO_GRAY8 = 1,` and `LF_VIDEO_RGB24 = 2,`; the input sample enum currently contains `LF_INPUT_AT_ADVANCE_START = 1`. Add a distinct index format without relabeling old values, then align header declarations, contract, profile docs, example, and assertions. [VERIFIED: [libfuturo.h](../../../include/libfuturo/libfuturo.h#L42-L53); recommendation follows D-09]

The installed Muhtari target must stay opt-in and its exported link requirements must resolve from the relocated prefix. Because Muhtari returns before its top-level installation/export section in an embedded build, a successful build-tree link alone is insufficient. The relocated consumer must find the installed libfuturo package, resolve the Muhtari archive/header from the moved prefix, and link without checkout/build access. [VERIFIED: pinned [CMakeLists.txt](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt#L97-L140); local [package config](../../../cmake/libfuturoConfig.cmake.in#L1-L27) and [installed consumer](../../../tests/installed-consumer/CMakeLists.txt#L20-L77)]

### Data and Timing Flow

```text
host logical mask
  -> pending libfuturo input
  -> Muhtari extended input packet
  -> first fast-boot opcode on initial packet; VBLANK-start latch thereafter
  -> bounded frame call
  -> cumulative frame progress, raw one-byte color numbers, mono S16 samples
  -> independent consumer oracle and buffer canaries
```

At the core boundary, input packets are validated before they become pending. `muhtari_run_frame` checks video pitch and audio capacity before it latches input or executes the next interval. The first input packet in extended mode is applied before the first fast-boot opcode; later packets reach the machine at VBLANK start. Preserve the profile's declared advance-start semantics and do not claim the host mask echo proves the core read the ports. [VERIFIED: [ports.c](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L603-L683), [frame.c](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/frame.c#L22-L70), and local [libfuturo.h](../../../include/libfuturo/libfuturo.h#L112-L139)]

### Package Structure

- Keep the public contract and profile documentation at the current public API/documentation boundary. The local source declares profile, input, load, advance and capability calls in [libfuturo.h](../../../include/libfuturo/libfuturo.h#L183-L218).
- Put Muhtari-specific state ownership and status/output mapping in one thin adapter patterned after the current [Nesturbator adapter](../../../src/nesturbator_adapter.c).
- Use the current CMake pin-validation and installed consumer patterns, but add Muhtari export handling explicitly because upstream's subproject return skips its own package install.
- Keep the fixture description/generator and expected output values separate, following the existing `fixture`/`oracle` split in [tests](../../../tests/installed-consumer/CMakeLists.txt#L96-L123).
- Reuse the current prefix relocation path; do not create a second weaker packaging-only consumer route.

## Don't Hand-Roll

| Problem | Don't build | Use instead | Why |
|---------|------------|-------------|-----|
| Console machine behavior | A second CPU/video/audio implementation in libfuturo | The exact pinned Muhtari static core behind a thin adapter | The phase is specifically a second-core integration proof. |
| Physical input devices | Keyboard/controller APIs in the core contract | Logical masks at the host boundary and Muhtari's selected digital-joystick ports | Physical device ownership stays with the host; D-01/D-02 fix this profile's logical mapping. |
| Pixel presentation | RGB palette conversion, grayscale mapping, or a display abstraction | Raw INDEX8 bytes and profile metadata | The renderer/palette is explicitly deferred and native values must remain truthful. |
| General machine snapshot or battery recovery | Snapshot format or save/restart logic | Explicit unsupported capability in this phase; battery recovery is Phase 6 | Avoids expanding the phase and mixing snapshots with persistent game progress. |
| Expected core behavior | Runtime-generated expected values from the same core under test | A separate project-owned literal/value oracle and a negative control that intentionally disagrees | Prevents fixture/core output from becoming its own oracle. |

## Common Pitfalls

### First Advance Is a Partial Startup Interval

**What goes wrong:** Treating the first successful `advance` as a full 119,402-tick interval or expecting the steady 800/801 sample count.  
**Why:** A no-BIOS NTSC load hands off 8,190 ticks before VBLANK. The first frame returns 54 samples and leaves unscanned image rows zero-filled; later frames are full intervals.  
**How to avoid:** State the exact steady cadence separately from the first-call exception; make expected output and progress cover the first and steady advances. Do not describe each frame unit as equal elapsed time.  
**Evidence:** [embedding.md](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L377-L388), [frame.c](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/frame.c#L43-L55).

### Host Echo Is Not Input-Read Evidence

**What goes wrong:** Passing because `sampled_buttons` equals the submitted mask without demonstrating the diagnostic observed both ports.  
**Why:** `lf_set_input` queues host logical state; the public libfuturo API does not expose arbitrary guest RAM. The saved decisions explicitly require a diagnostic that reads both ports.  
**How to avoid:** Make each port affect an observable result (recommended: selected pixel colors and/or a deterministic audio choice) and compare that result against independently authored expectations across initial and steady sampling points. The exact minimal ROM behavior remains an implementation uncertainty for the tracer task.  
**Evidence:** [contract.md](../../../docs/contract.md#L65-L83), [libfuturo.h](../../../include/libfuturo/libfuturo.h#L183-L218), and locked D-02/D-06.

### The Upstream Install Block Is Not Reached When Embedded

**What goes wrong:** Building successfully through `FetchContent` and assuming the resulting `muhtari::muhtari` alias appears in the installed package.  
**Why:** The pinned source returns at `if(NOT PROJECT_IS_TOP_LEVEL)` before its `install(TARGETS ...)` and `install(EXPORT ...)` section.  
**How to avoid:** The libfuturo-enabled install must own the static target/export, installed header, config lookup and license/notice files, or explicitly package a separate installed dependency. Then verify the moved package with a downstream link.  
**Evidence:** [CMakeLists.txt](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt#L97-L140), [embedding.md](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L1-L31).

### An Indexed Byte Is Not a Color

**What goes wrong:** Treating the 8-bit color number as grayscale/RGB or comparing after an unscoped palette transform.  
**Why:** Muhtari returns native indexed bytes; the host palette helper is a separate component with additional provenance and notices.  
**How to avoid:** Compare raw color-number bytes. Verify pitch, geometry, row extent, audio capacity, and sentinels around both outputs. Use overflow-safe `size_t` extent arithmetic for padded rows.  
**Evidence:** [muhtari.h](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L33-L67), [embedding.md](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L111-L148), D-09/D-10.

### Refusal Tests Must Prove Session Continuation

**What goes wrong:** Asserting only the refused-load status or comparing against another output generated by the same failed-path code.  
**Why:** The requirement is that the prior session remain usable and continue according to the independent expected behavior.  
**How to avoid:** Run a known session, submit input, attempt a clearly invalid replacement, assert refusal, then advance and check the preserved session's expected progress/index/audio values. A paired unaffected session may add diagnostic strength, but cannot replace the independent oracle.  
**Evidence:** [instance.c](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/instance.c#L316-L385), [contract.md](../../../docs/contract.md#L54-L63), D-08.

### A Passing Comparator Needs a Calibrated Negative Control

**What goes wrong:** Assuming a normal matching result proves the comparator checks every required field.  
**Why:** A comparator can silently omit index pixels, audio samples, input effects, or counts and still pass normal output.  
**How to avoid:** Deliberately perturb one expected INDEX8 value and require the same comparator used by the passing consumer to fail; keep an independent PCM and count assertion too. Preserve this as a required route.  
**Evidence:** Phase 5 execution seams in [ROADMAP.md](../../ROADMAP.md) require the indexed mismatch to fail the same comparator.

### Do Not Promote the Candidate Before the Installed Consumer Runs

**What goes wrong:** Calling the source pin, a source-level inspection, or a direct upstream runner a qualified Phase 5 result.  
**Why:** Current state says the candidate and fixture are source-inspected only; the accepted proof is the public consumer against installed, relocated artifacts.  
**How to avoid:** Record exact origin, commit, clean source, toolchain/profile, exported artifacts and consumer identity in the local result. Do not run sibling workflows or the exhausted hosted CI allowance.  
**Evidence:** [STATE.md](../../STATE.md#L143-L148), D-12, Phase 5 [ROADMAP.md](../../ROADMAP.md).

## Code Examples

The current libfuturo public call sequence already separates profile lookup, pending input, and guest work. This is a shape reference; Phase 5 still needs to add the truthful indexed metadata and Muhtari routing:

```c
lf_profile profile = {0};
profile.struct_size = sizeof profile;
lf_status status = lf_get_profile(profile_id, &profile);

lf_input input = {0};
input.struct_size = sizeof input;
input.buttons = logical_mask;
status = lf_set_input(instance, &input); /* queues state; does not run guest work */

lf_run_request request = {0};
request.struct_size = sizeof request;
request.work_units = requested_frames;
request.video_data = pixels;
request.video_capacity_bytes = video_extent;
request.video_stride_bytes = video_stride;
request.audio_data = samples;
request.audio_capacity_samples = audio_capacity;
status = lf_advance(instance, &request, &result);
```

The declarations and fields above are read from the current local header: it defines `lf_profile`, `lf_input`, `lf_run_request`, `lf_run_result`, and `lf_get_profile`/`lf_set_input`/`lf_advance` at [libfuturo.h](../../../include/libfuturo/libfuturo.h#L75-L139) and [L150-L218]. `LF_INPUT_AT_ADVANCE_START = 1` is the currently declared sample policy; `lf_run_request` output spans must be valid/disjoint per [contract.md](../../../docs/contract.md#L37-L52). Do not copy Nesturbator's color format or input mask into the Muhtari profile. [VERIFIED: source read; recommendation: locked Muhtari decisions]

## State of the Art

| Existing approach | Phase 5 approach | Impact |
|-------------------|------------------|--------|
| Profile video formats are currently `LF_VIDEO_GRAY8` and `LF_VIDEO_RGB24`. | Add an explicit third INDEX8/color-number meaning while preserving the existing values. | Existing profile interpretations remain unchanged; hosts can distinguish raw indexed data. |
| Existing relocated consumer proves libfuturo plus Nesturbator artifacts. | Extend the same consumer/package pattern for the Muhtari-enabled artifact set. | Establishes a real second-core public consumer without a second packaging harness. |
| The shipped consumer profile uses Nesturbator and a distinct test fixture/oracle. | Add Muhtari as an optional exact-pinned profile with its own fixture/oracle. | Tests contract generality while keeping the optional core out of the default dependency surface. |

The local values are verified from the opened source, including the quoted enum members `LF_VIDEO_GRAY8 = 1,`, `LF_VIDEO_RGB24 = 2,`, and `LF_INPUT_AT_ADVANCE_START = 1`. [VERIFIED: [libfuturo.h](../../../include/libfuturo/libfuturo.h#L42-L53)]

## Assumptions Log

No new product assumptions are required. The implementation must resolve the following experiment before it can claim the user-approved acceptance:

| # | Claim needing proof | Section | Risk if wrong |
|---|--------------------|---------|---------------|
| E1 | A compact project-owned diagnostic can make both joystick ports affect a public output and still provide tractable independent index/audio expectations without a general assembler. | Summary / Common Pitfalls | If not, Phase 5 cannot truthfully prove guest input mapping at the current consumer boundary; the smallest test-only fixture-generation tool or an agreed contract adjustment may be needed. |

## Open Questions (RESOLVED for planning)

1. **Can one small original diagnostic expose each port through the public output boundary? (RESOLVED)**
   - What we know: Muhtari can run the extended input packet and outputs INDEX8 plus audio; libfuturo does not expose arbitrary CPU RAM, and D-06 requires observable use of both ports.
   - Planning resolution: Plan 05-01 Tasks 1–2 select an original C-built 7800 linear diagnostic that makes both joystick ports observable through raw INDEX8 output and produces deterministic non-silent TIA audio. Fixture construction and independently authored indexed/audio expectations remain separate, per D-06/D-07.
   - Execution evidence still required: The first relocated installed-consumer tracer must establish the admitted ROM/control flow, two-port observations, and independent expected values. Source inspection has not proven this fixture works. A test-only generation tool remains evidence-triggered under D-07 if the selected C builder is inadequate; no runtime dependency or contract change is implied.

2. **Which install/export implementation best represents the optional core? (RESOLVED)**
   - What we know: Embedded Muhtari CMake returns before its install/export code; the existing consumer expects dependencies and archives beneath one moved prefix.
   - Planning resolution: Plan 05-01 Task 1 selects a libfuturo-owned same-prefix Muhtari install/export, with its declared `muhtari::muhtari` target and a colocated package config generated from `cmake/muhtariConfig.cmake.in`, conditional on the default-off Muhtari option. The package includes the public header, normal archive, license, and notices per D-11/D-12.
   - Execution evidence still required: The first relocated installed-consumer tracer must establish exportability, target/include/config locations, the downstream link, and moved execution. The selected approach is a planning decision, not an executed package result.

Both planning choices are resolved by Plan 05-01 within the approved scope. Their runtime feasibility remains an acceptance risk for its first tracer; no implementation, build, test, or qualification result is claimed here.

## Environment Availability

| Dependency/tool | Required by | Available | Observed version | Fallback |
|-----------------|-------------|-----------|------------------|----------|
| Apple Clang | C17 adapter and consumer build | Yes | 21.0.1 | None needed in current Darwin/arm64 environment |
| CMake | Configure, package/export and build | Yes | 4.4.3 | Minimum project declaration is 3.25; actual build remains unrun |
| CTest | Required local test routes | Yes | Installed | None needed |
| xcrun / macOS SDK selection | Canonical `scripts/check.sh` profile | Yes | Available | No fallback is authorized; this checkout's canonical script requires it |
| Git | Exact public source identity | Yes | 2.41.0 | None needed |
| Ninja | Local build generator option | Yes | Installed | CMake's selected/default generator also remains viable; not yet exercised |
| Public network access | Fetch exact source commit during implementation | Available | Read-only source fetch succeeded | No local sibling checkout or source override is permitted |

**Missing dependencies with no fallback:** None observed for the selected local profile. This is availability evidence only; it is not a build or test result.

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Language/build | C17 and CMake |
| Test runner | CTest, with explicit required-test/target/result manifests |
| Canonical command | `./scripts/check.sh` |
| Consumer boundary | A separate downstream CMake project finds and links installed `libfuturo::libfuturo` after the prefix moves |
| Phase-specific evidence today | Not implemented; exact-pin, fixture, adapter, index/audio oracle, refusal continuation and relocation integration are still to be added |

### Phase Requirements to Test Map

| Requirement | Behavior | Test type | Automated command | Existing coverage |
|-------------|----------|-----------|-------------------|------------------|
| CORE-09 | Query exact cadence, INDEX8 geometry/meaning, input mask and sampling, audio format/bounds, limits, unsupported capabilities | Public profile/capability consumer | `./scripts/check.sh` | Gap: Muhtari profile and INDEX8 contract do not exist yet |
| REAL-03 | Create/load exact-pinned NTSC profile with owned fixture; refusal leaves active session usable | Installed public C consumer | `./scripts/check.sh` | Gap: Muhtari source probe/adapter/fixture do not exist yet |
| CORE-10 | Exercise both ports at documented sampling points; compare frame progress, raw pixels and PCM to independent values; protect buffer extents | Installed consumer plus required CTest oracle control | `./scripts/check.sh` | Gap: Muhtari-specific behavior and comparator control do not exist yet |
| CONS-03 | Configure, build, relocate and run against declared installed artifacts with source/build/sibling access blocked | Relocated downstream consumer | `./scripts/check.sh` | Existing relocation harness is the analog; Muhtari target/package path is not covered |

### Sampling and Negative Controls

- Query profile metadata before allocating video/audio; after successful load, use the source-reported geometry and sample bound.
- Test the first partial advance separately from steady intervals: 54 first-frame samples, then 800/801 steady samples; verify cumulative frame work does not imply equal wall duration.
- Surround video/audio storage with sentinels and use padded rows. Assert raw index values and padding/outer guards independently.
- Use logical input sequences that distinguish port 0 and port 1; verify the initial packet and a later VBLANK-sampled update. Comparing only `sampled_buttons` against the submitted mask is not sufficient evidence of guest input observation.
- Attempt a rejected replacement load, then check the old session's next progress and A/V against independent expectations.
- Deliberately perturb an expected indexed pixel and require the same normal comparator to fail. Also validate exact PCM/count values and missing/malformed result paths if the test harness serializes evidence.
- Keep prior synthetic and Nesturbator checks in the canonical inventory. Extend the required manifests so a missing Muhtari test or unsupported/skip route fails closed.
- Use the installed consumer for final evidence; source-only tests may support development but do not satisfy CONS-03 or REAL-03.

### Wave 0 Gaps

- No separate pre-phase setup is needed. The Phase 5 tracer itself must add the Muhtari option/source probe, adapter and metadata, the owned fixture/oracle pair, required consumer tests, and relocation/package route before expansion tasks proceed.

## Security Domain

This is a native C library integration, not a web application. ASVS is a web application/service standard, so the table below maps only relevant controls and does not claim full ASVS conformance. Phase risks are untrusted media at the API boundary, memory bounds, dependency substitution, and failures in trusted in-process code. A malformed ROM or core defect is not contained by the adapter. Use only project-owned generated content, validate fixture/source/artifact identity, and preserve output bounds/canaries. [CITED: [OWASP ASVS 5.0.0](https://asvs.owasp.org/) describes its scope as web applications and services; local trust boundary: [AGENTS.md](../../../AGENTS.md); [Muhtari load validation](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/instance.c#L316-L385); [public contract](../../../docs/contract.md#L37-L63)]

### Applicable ASVS Categories (5.0.0, mapped to this native integration)

| Category | Applies | Phase control |
|----------|---------|---------------|
| V2 Validation and Business Logic | Yes | Validate profile, media/load status, input masks, buffer spans, strides, capacities, and checked output extents at the public C boundary. |
| V5 File Handling | Yes | Treat the caller-supplied ROM image as untrusted bytes; enforce supported image lengths and preserve the old session after refused load. |
| V6 Authentication | No | The SDK has no account or identity flow. |
| V7 Session Management | No | No web login/session lifecycle exists; `lf_instance` lifetime is a native handle contract, not an authenticated web session. |
| V8 Authorization | No | This phase has no principal, role, or permission system. |
| V11 Cryptography | No | This phase does not add cryptographic operations, secrets, or encrypted storage. |
| V15 Secure Coding and Architecture | Yes | Keep the core in-process and trusted as documented, pin source identity, and preserve the thin adapter boundary. |
| V16 Security Logging and Error Handling | Yes | Return explicit public status on rejected loads/capacity errors; do not expose paths or internal sensitive data in public errors. |

| Threat pattern | STRIDE | Mitigation/evidence |
|----------------|--------|---------------------|
| Wrong or substituted source tree | Tampering | Require public origin, full commit, clean tree and artifact identity before configure/use; reject local source override. |
| Invalid media or unsupported profile data | Tampering / denial of service | Keep media limits/status mapping explicit; test refused load and preservation of active session. This is validation, not sandboxing. |
| Incorrect output capacity/stride | Tampering / memory safety | Preflight capacity, checked extent arithmetic, disjoint host spans, padded rows and canary assertions. |
| Core crash or memory corruption | Denial of service | Disclose accepted in-process trust boundary; plugins/crash isolation are deferred and must not be implied. |

## Sources

### Primary (MEDIUM confidence for source-only behavior; not runtime qualification)

- Exact pinned Muhtari public source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`: [CMakeLists.txt](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt), [public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h), [embedding docs](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md), [frame code](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/frame.c), [input code](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c), [load/info code](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/instance.c), [version](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/version.txt), [license](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/LICENSE), and [notices](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/THIRD-PARTY-NOTICES.md).
- Local accepted phase scope and source candidates: [05-CONTEXT.md](05-CONTEXT.md), [ROADMAP.md](../../ROADMAP.md), [REQUIREMENTS.md](../../REQUIREMENTS.md), [PROJECT.md](../../PROJECT.md), [STATE.md](../../STATE.md), [WORKFLOW.md](../../WORKFLOW.md), and [v1.1 options](../../research/v1.1-options.md).
- Local implementation patterns: [public contract](../../../docs/contract.md), [public C API](../../../include/libfuturo/libfuturo.h), [Nesturbator adapter](../../../src/nesturbator_adapter.c), [exact pin probe](../../../cmake/NesturbatorProbe.cmake), [installed package config](../../../cmake/libfuturoConfig.cmake.in), [consumer CMake project](../../../tests/installed-consumer/CMakeLists.txt), [relocation script](../../../tests/installed-consumer/relocate-consumer.sh), and [canonical check](../../../scripts/check.sh).

### Secondary

- Implementation choices are determined by the locked phase context and the opened local/pinned primary sources; OWASP is cited only for the ASVS scope/category mapping below.
- OWASP ASVS 5.0.0 overview and category taxonomy: [scope and version](https://asvs.owasp.org/) and [category names](https://cornucopia.owasp.org/taxonomy/asvs-5.0).
- GSD's configured Brave/websearch seam reported unavailable because `BRAVE_API_KEY` is unset. Exact upstream source files and commit metadata were fetched directly from GitHub's public raw/API endpoints instead; no search-result claim is used as authority.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — verified against the current local build files and the exact pinned upstream source; no registry package was added.
- Package architecture: HIGH — the embedded early return and local relocation/export patterns were inspected directly.
- Timing/input behavior: MEDIUM — pinned source and documentation agree, but no phase consumer has executed the path.
- Diagnostic/oracle feasibility: LOW until the first tracer is built and run — the public boundary has no general guest-memory read, and both-port observability must be proved from outputs.

**Research date:** 2026-11-02  
**Valid until:** Source facts remain tied to the exact commit. Recheck only if the selected pin or accepted phase scope changes.
