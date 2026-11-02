# Phase 5: Installed Muhtari Session - Context

**Gathered:** 2026-11-02
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver a separate relocated consumer that uses installed public libfuturo artifacts to run one exact-pinned Muhtari NTSC profile. The consumer must query truthful profile limits and metadata, submit logical joystick input, advance bounded work, check indexed video and audio against independent expectations, and verify that a refused load leaves the prior session usable. The source pin is still a research candidate until this consumer executes it.

This phase does not include battery-save recovery (Phase 6), a renderer or player UI, snapshots, other regions or controller families, browser execution, hardware, broad compatibility, stable ABI claims, hosted CI, sibling-repository operations, publication, or a software release.
</domain>

<decisions>
## Implementation Decisions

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

### The agent's Discretion
Choose exact C field names/layout, profile identifier, optional CMake target/option names, and the smallest maintainable fixture generator. Keep the public contract experimental, preserve the trusted in-process model, and avoid adding a production/runtime dependency. If packaging evidence forces a different opt-in layout, preserve the default dependency boundary and relocated-consumer proof.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope, requirements, and workflow
- .planning/ROADMAP.md — Phase 5 goal, requirements, success criteria, execution seams, and explicit out-of-scope boundary.
- .planning/REQUIREMENTS.md — CORE-09, REAL-03, CORE-10, CONS-03 and the v1.1 profile constraints.
- .planning/PROJECT.md — accepted architecture, trusted-core model, dependency preference, source and authority limits.
- .planning/STATE.md — current v1.1 status, evidence limits, and preserved stops.
- .planning/WORKFLOW.md — research, planning, implementation, verification, review, and handoff defaults.
- .planning/PRODUCT-ROADMAP.md — later rendering, browser, snapshot, and compatibility promotion triggers.
- .planning/research/v1.1-options.md — selected second-core outcome and current Muhtari source candidate.

### Contract and integration patterns
- docs/contract.md — current public input, time, output, capability, and failure obligations.
- include/libfuturo/libfuturo.h — current public C records, enums, limits, and API declarations.
- docs/nesturbator-profile.md — example of profile-specific input, timing, buffers, and media semantics.
- docs/research/upstream-2026-10-31/10-muhtari-integration.md — source-inspected API fit, owned battery diagnostic and its limits.
- src/synthetic.c — profile dispatch, capability reporting, instance lifecycle, and public operation routing.
- src/nesturbator_adapter.c — existing thin adapter, metadata, bounded buffers, and failure mapping.
- src/libfuturo_internal.h — internal adapter boundary.

### Build, package, and consumer proof
- CMakeLists.txt — current library targets, dependency wiring, installed targets, canonical tests, and result inventory.
- cmake/NesturbatorProbe.cmake — exact public-source pin, override rejection, origin/revision/clean-tree validation pattern.
- cmake/libfuturoConfig.cmake.in — current installed dependency resolution that must remain conditional for Muhtari.
- tests/installed-consumer/CMakeLists.txt — downstream package resolution, target/archive identity, and normal link checks.
- tests/installed-consumer/relocate-consumer.sh — moved-prefix isolation and consumer execution pattern.
- scripts/check.sh — canonical local/CI verification entry point.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- The opaque lf_instance and profile dispatcher in src/synthetic.c route profile metadata, creation, input, advance, capabilities, and session calls. Extend this pattern for a Muhtari owner rather than introducing a new public entry point.
- src/nesturbator_adapter.c provides a close model for allocator ownership, source metadata, input capture, output buffer sizing, and failure mapping.
- The installed-consumer CMake project and relocation script already verify resolved package paths and block access to source/build paths while running a downstream binary.

### Established Patterns
- Core-specific behavior lives in thin C adapters; core semantics stay separate from host devices and rendering.
- Profiles state their own accepted logical-input mask, guest-work bounds, A/V formats and unsupported capabilities.
- Exact source pins and declared dependencies are validated before use. Generated test content and independent expected values remain separate.
- Standard public calls are synchronous and serialized per instance; native cores remain trusted in-process code, not isolated plugins.

### Integration Points
- A Muhtari adapter connects through src/libfuturo_internal.h and src/synthetic.c and is enabled through CMake/package configuration.
- The public contract, profile documentation, examples and assertions must agree on frame-rate, input, INDEX8 and audio semantics.
- The relocated consumer must resolve the Muhtari-enabled libfuturo and Muhtari artifacts under its moved install prefix, with no source-tree, build-tree or sibling paths.

</code_context>

<specifics>
## Specific Ideas

The pinned source and fixture references consulted are [Muhtari's public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h), [input and timing documentation](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md), [frame implementation](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/frame.c), [input latch implementation](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c), [profile implementation](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/instance.c), [battery diagnostic source](https://github.com/szTheory/muhtari/blob/4642ded6d026f456acf798a43efb081b76987018/tests/diag/battery.s), [fixture manifest](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/roms/manifest.txt), and [palette helper](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/host/palette.c). This is source inspection only and does not qualify the core or fixture for Phase 5.

The maintainer selected all discussion areas and authorized applying the evidence-backed recommendation package within Phase 5. On 2026-11-02, the maintainer directed execution after reviewing the completed Phase 5 plans; that authorization covers this phase's planned implementation and required local checks within the stated boundary.

</specifics>

<deferred>
## Deferred Ideas

### Reviewed Todos
None matched Phase 5.

Defer palette/display APIs until a renderer is selected; also defer player UI, native/browser qualification, snapshots, other regions/devices, broader compatibility, stable API/ABI promises, hosted runs, hardware, publication and release work. These are outside the approved v1.1 Phase 5 boundary or retain their existing promotion triggers.

</deferred>

---

*Phase: 5-Installed Muhtari Session*
*Context gathered: 2026-11-02*
