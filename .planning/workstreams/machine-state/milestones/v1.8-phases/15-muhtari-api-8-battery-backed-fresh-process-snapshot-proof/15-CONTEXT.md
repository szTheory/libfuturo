# Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof - Context

**Gathered:** 2026-11-08
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify one exact Muhtari API 8 battery-backed A78 profile through the public LibFuturo API on local macOS arm64. Preserve the existing API 7 `muhtari-ntsc-v1` route and default-off installation. Prove the orderly Process A / fresh Process B snapshot, save-custody, refusal-preservation, independent continuation, and relocated installed-consumer workflow for both source and installed consumers. The nine accepted requirements and explicit exclusions are in [REQUIREMENTS.md](../REQUIREMENTS.md); this is a compatibility proof for the selected pin, not a general portability or crash-durability claim.
</domain>

<decisions>
## Implementation Decisions

### API 8 profile and package identity
- **D-01:** Keep `muhtari-ntsc-v1` bound to API 7 and add opt-in `muhtari-ntsc-v2` for Muhtari v0.11.1 at source `d58f125297c4d63a7a8108112a5eafff6f53a76a` (API 8, ABI 1, behavior revision 6, native state format 1). Keep `muhtari-ntsc-battery-diagnostic` as the selected effective configuration. Do not silently replace or requalify API 7.
- **D-02:** Add an explicit API selector, recommended as `LIBFUTURO_MUHTARI_API_REVISION` with API 7 remaining the existing/default selection. Build API 8 in its own build tree and install prefix. Keep the logical imported targets `libfuturo::libfuturo` and `muhtari::muhtari`; do not add side-by-side namespaced variants for this one-profile proof. The installed LibFuturo package must report the selected Muhtari API revision and pinned source/version, and consumers must verify the resolved config and archives live under the expected prefix. Do not treat target names alone as package identity.
- **D-03:** Preserve the default-off base install and API 7 test path. API 8 is explicitly opted in and independently identified by profile, API revision, exact source pin, package/build identity, and result evidence. API/ABI and snapshot-format stability remain unpromised.

### Generated fixture and replay
- **D-04:** Use a project-generated A78 fixture with the selected NTSC HSC plus SaveKey topology and a literal oracle for the entire 34,816-byte active battery span. Do not add upstream ROM bytes or a runtime dependency.
- **D-05:** Prefer to capture a pending SaveKey page write at a deterministic public frame boundary, so the snapshot covers the pending transaction as well as battery bytes. The upstream API 8 test suggests SaveKey address 3, value `0x5A`, aggregate offset 2051 as a candidate; verify those literals against the project-generated fixture before fixing the oracle. Process A captures R2 while the page is pending, advances until it publishes and commits the host-selected R3 save. Fresh B imports R3 before positive guest work, restores the pending snapshot to R2, preserves the host R3 file/acknowledgment through restore and a controlled pre-rename commit failure, then publishes the pending page and checks independent literal continuation. Use only B-local generation comparisons. First establish the frame boundary through public calls; if it is unstable, use stable completed-write checkpoints and explicitly leave pending-page behavior unclaimed. Do not inspect private Muhtari state to qualify the public route.

### Snapshot, save custody, and proof boundaries
- **D-06:** Reuse the public `lf_*` snapshot contract and project-owned identity/hash helpers. Validate exact LibFuturo and Muhtari builds, API/ABI/behavior/state-format versions, profile, effective options/configuration, content digest, and exact extents before native restore. SHA-256/CRC checks establish identity/corruption detection, not authentication. Keep the native envelope internal and exact-build scoped; do not add portability or stable-format promises.
- **D-07:** Cover envelope/preflight refusals and at least one checksum-valid native semantic-invalid state as distinct fault classes. Each refusal must leave B's independent continuation, full battery span, B-local generation, and exact host-selected save/acknowledgment unchanged. The host owns checkpoint/save files, staging, commit decisions, reopen/readback, and durable acknowledgments. Only a verified explicit host commit may change the selected acknowledgment.
- **D-08:** Run one shared public-consumer behavior suite as distinct source and relocated installed artifact-bound routes. Each route gets its own A/B processes and records its actual core/package, executable, fixture, checkpoint, and report identities. Do not substitute a source run for installed proof or duplicate the full oracle matrix when a shared suite can exercise both routes.

### Automated verification and CI
- **D-09:** Register API 8 behavior checks in a dedicated API 8 local configure/build/test route, separate from the existing API 7 canonical build. The agent runs the complete useful local checks and closes automated coverage without asking the maintainer to repeat test results as UAT. No hosted CI run or CI workflow change is part of this milestone's approved scope. Do not infer an efficiency bottleneck without timing evidence; when a future CI run is in scope, inspect critical-path timings and retain distinct coverage while removing only evidenced duplicate toil.
- **D-10:** Prefer existing CMake/CTest, C17, generated fixtures, installed-consumer, process-supervisor, and SHA-256 facilities. Add no dependency unless implementation evidence establishes a material need; copied helpers require provenance and maintenance ownership.

### the agent's Discretion
- Choose internal file layout and implementation factoring that fit current adapter and supervisor seams while preserving the decisions above.
- Select the smallest deterministic guest program and literal frame/video/audio oracle after exercising the fixture through public calls.
- If a pending-page public boundary cannot be made stable, use the explicitly documented completed-write fallback and keep the evidence claim narrow.
</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted scope and workflow
- `.planning/workstreams/machine-state/ROADMAP.md` — Phase 15 goal, success criteria, scope limits, and phase numbering.
- `.planning/workstreams/machine-state/REQUIREMENTS.md` — accepted nine requirements and explicit out-of-scope cases.
- `.planning/workstreams/machine-state/STATE.md` — current workstream position and inherited v1.7 decisions.
- `.planning/workstreams/machine-state/milestones/v1.8-research/SUMMARY.md` — exact pin, alternatives, findings, direct upstream source links, and remaining empirical questions.
- `.planning/workstreams/machine-state/milestones/v1.8-research/STACK.md`, `FEATURES.md`, `ARCHITECTURE.md`, `PITFALLS.md` — focused research details.
- `.planning/WORKFLOW.md` — research fan-out, zero-user-UAT, evidence, and CI-efficiency defaults.
- `.planning/PRODUCT-ROADMAP.md` — rolling product direction; v1.8 does not revise product-wide priorities.
- `.planning/PROJECT.md` — shared project architecture, security, dependency, and evidence constraints.

### Public behavior and existing implementation
- `include/libfuturo/libfuturo.h` — public snapshot API, ownership and failure declarations.
- `docs/contract.md` §LC-SNAPSHOT-01–05 — snapshot identity, restore/refusal effects, host custody, and exact-route evidence boundaries.
- `docs/muhtari-profile.md` — current API 7 profile, configuration, output behavior, battery extent, and optional-package boundaries.
- `docs/muhtari-save-fixture.md` and `docs/muhtari-session-fixture.md` — existing generated fixture provenance, topology, timing, and literal-oracle patterns.
- `src/muhtari_adapter.c` — existing API 7 adapter/profile seam.
- `src/nesturbator_adapter.c` and `src/sha256.c` — established identity envelope, preflight refusal, and project-owned digest patterns.
- `tests/installed-consumer/muhtari_fixture.h`, `muhtari_save_oracle.h`, `muhtari_oracle.h`, `muhtari_save.c`, and `muhtari_session.c` — project-generated Muhtari consumer and full-span oracle patterns.
- `tests/nesturbator_fresh_process_supervisor.sh` and `tests/installed-consumer/relocate-consumer.sh` — bounded process lifecycle, relocation, artifact identity, and fail-closed report patterns.
- `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, `cmake/libfuturoConfig.cmake.in`, `cmake/muhtariConfig.cmake.in`, and `tests/installed-consumer/CMakeLists.txt` — optional dependency pin, package exports, and relocated-consumer checks.
- `scripts/check.sh` and `.github/workflows/native.yml` — current local canonical check and hosted CI entry point; v1.8 does not trigger or modify hosted CI.

### Primary upstream sources
- Muhtari v0.11.1 release/source/API 8 details are linked in `milestones/v1.8-research/SUMMARY.md`; exact source commit: `d58f125297c4d63a7a8108112a5eafff6f53a76a`.
- The pinned Muhtari `docs/embedding.md`, `src/state.c`, and `tests/core/test_state.c` define API 8 save/load, validation, SaveKey pending-write, and restore-generation behavior. The research summary contains direct immutable links.
- [CMake 3.25 FetchContent documentation](https://cmake.org/cmake/help/v3.25/module/FetchContent.html) — commit-pinned dependency acquisition and separate configure-tree behavior.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `muhtari_fixture.h` builds an A78 image from project-authored C bytes; extend its recipe or add a focused variant for HSC/SaveKey state rather than downloading/storing a protected image.
- `muhtari_save_oracle.h` independently checks all 34,816 battery bytes and existing host save logic provides controlled pre-rename failure and exact reopen/readback.
- `nesturbator_adapter.c` has a mature snapshot identity/preflight/restore implementation and `sha256.c` supplies an owned hash helper; reuse behavior patterns without claiming identical native semantics.
- Existing fresh-process supervisor and relocation scripts already capture ordered child results, timeouts, moved package resolution, and separate artifact/report identities.

### Established Patterns
- Public `lf_*` calls are the qualification boundary. The current Muhtari adapter is API 7 and reports snapshots unsupported; API 8 must be an explicit route, leaving API 7 unchanged.
- Muhtari builds/install under conventional target and package names. Separate build/install prefixes plus explicit package metadata and artifact checks avoid cross-version collisions without needless target namespaces.
- Snapshot refusal checks compare against an independent continuation/control and verify full-span media, rather than trusting only status codes or checksums.
- Main CI currently runs the API 7 canonical script. New API 8 qualification stays local and separately invoked for this milestone; do not add a hosted action or weaken existing required checks.

### Integration Points
- `CMakeLists.txt` and `cmake/MuhtariProbe.cmake` select/pin API 7 and export the optional package; add a distinct API revision route while retaining API 7 as the existing default.
- `src/muhtari_adapter.c` resolves the profile, reports Muhtari versions and owns frame/media operations; add API 8 capability and snapshot calls behind the API 8 profile.
- `tests/installed-consumer` contains the source and relocated installed consumers, fixture generator, oracles and save transaction harnesses; the phase adds a separate A/B snapshot journey and identity-bound reports.
- `docs/contract.md`, `docs/muhtari-profile.md`, and fixture documentation must describe only the selected API 8 evidence and retain API 7 behavior and orderly-restart limits.
</code_context>

<specifics>
## Specific Ideas

The complete proof follows A: capture R2 while a SaveKey page is pending, publish/host-commit R3, close the checkpoint and exit orderly; then B: reopen, validate exact identity, import R3 before guest work, restore R2 and the pending transaction, preserve the selected host save through a controlled failed replacement, explicitly commit only after exact reopen/readback, and independently continue through the pending write. Use a project-generated fixture and separate source/relocated installed evidence. Muhtari exposes no source tick count, so do not invent one.
</specifics>

<deferred>
## Deferred Ideas

- No additional ideas were raised. Crash/power-loss recovery, cross-build portability, other cores/profiles/targets, hardware/browser qualification, release/publication, sibling-project operations, and the separate v1.3 NES gate remain outside this phase.
</deferred>

---

*Phase: 15-Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof*
*Context gathered: 2026-11-08*
