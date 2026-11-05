# Phase 11: In-Process Snapshot Capture and Restore - Context

**Gathered:** 2026-11-05
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver caller-owned, bounded machine-state capture and restore through the public LibFuturo consumer boundary for the approved Nesturbator source pin, profile, configuration, and generated battery-free NROM fixture. Capture and restore apply within one process and the same live loaded instance at serialized API-call boundaries. The proof covers the existing local macOS arm64 source and relocated installed-consumer routes.

The accepted boundary is the machine-state workstream's v1.4 roadmap. Phase 11 does not depend on or change v1.3 Phases 9–10 or their release gate. Durable state files, process-restart recovery, battery-backed restore, portability, additional profiles/cores, browser or hardware qualification, rewind products, stable ABI, and release qualification remain out of scope.

</domain>

<decisions>
## Implementation Decisions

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

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Approved scope and project rules
- .planning/workstreams/machine-state/ROADMAP.md — Phase 11 goal, exact accepted source/profile/config/content scope, success criteria, required evidence, canonical command, and out-of-scope limits.
- .planning/workstreams/machine-state/REQUIREMENTS.md — SNAP-01 through SNAP-05.
- .planning/workstreams/machine-state/STATE.md — current workstream position and accepted decisions.
- .planning/PROJECT.md — shared trust model, ownership, compatibility, and dependency rules; v1.3 blocker remains separate.
- .planning/WORKFLOW.md — due diligence, bounded research, verification, and dependency defaults.
- docs/bootstrap/architecture.md § “Progress, snapshots, and speculative work” — identity, validate-before-apply, and separation from durable saves.
- docs/bootstrap/verification.md § “For save/state work” — restore refusal, identity mismatch, and boundary evidence.

### Public contract and existing implementation
- include/libfuturo/libfuturo.h — existing capability, profile, instance, buffer, and status declarations.
- docs/contract.md — shared ownership, serialized calls, limits, errors, and persistent-media separation.
- docs/nesturbator-profile.md — current selected-profile rules and present unsupported snapshot result.
- src/synthetic.c — public API dispatch, capability handling, and unsupported-route behavior.
- src/libfuturo_internal.h — private adapter interface.
- src/nesturbator_adapter.c — current adapter bookkeeping, including pending buttons and frame/tick history.

### Core and consumer evidence
- docs/research/upstream-2026-10-31/09-nesturbator-integration.md — source audit for the accepted exact Nesturbator pin and its native state API.
- cmake/NesturbatorProbe.cmake — exact-pin source acquisition.
- tests/nesturbator_session.c — generated real-core fixture, literal oracle, and source consumer patterns.
- tests/installed-consumer/nesturbator_session.c — public installed-artifact consumer patterns.
- tests/installed-consumer/relocate-consumer.sh — relocated consumer boundary and identity evidence.
- scripts/check.sh — canonical local acceptance route named by the roadmap.
- tests/installed-consumer/CMakeLists.txt — installed package resolution and separate consumer build.

### Missing roadmap reference
- .planning/workstreams/machine-state/notes/machine-state-in-process-candidate.md — referenced by the roadmap but missing in this checkout; use the existing exact-pin integration audit above until the reference is supplied or corrected.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- lf_get_capability and LF_CAP_SNAPSHOT already provide profile/configuration capability discovery. The Nesturbator capability currently reports unsupported; synthetic and Muhtari also have explicit unsupported paths.
- The Nesturbator dependency exposes a caller-buffer state-size/save/load API. The pinned native loader validates the payload before applying it.
- Existing C consumers, the generated project-owned NROM fixture, independent literal output expectations, and the installed-consumer relocation route provide the required proof seams.

### Established Patterns
- Public calls on one instance are serialized. Caller-owned spans have explicit capacity and lifetime rules; capacity and request validation happen before guest work.
- Public result records use struct_size; known unavailable capabilities return LF_UNSUPPORTED; insufficient caller capacity uses LF_BUFFER_TOO_SMALL.
- The Nesturbator adapter tracks pending buttons, frame/tick progress, tick validity, halt state, and other session flags outside the native core payload. Snapshot restore must keep the core and this bookkeeping coherent.
- A passing source-level test is not installed-consumer evidence. The roadmap requires both the source consumer and a separate consumer linked only to relocated installed artifacts.

### Integration Points
- Add public declarations to include/libfuturo/libfuturo.h, dispatch through src/synthetic.c, and implement the selected route in src/nesturbator_adapter.c; retain unsupported behavior for other adapters.
- Align the shared contract and docs/nesturbator-profile.md with API ownership, buffer sizing, identity, failure postconditions, and the same-process/same-instance limit.
- Add required result rows and negative controls to the existing real-core and relocated-consumer path used by scripts/check.sh; preserve current evidence identity binding.

</code_context>

<specifics>
## Specific Ideas

- The maintainer asked to discuss all identified areas and follow the research-backed recommendations. The accepted choices above follow that direction.
- At the exact accepted pin, Nesturbator's native state includes guest components, RAM, frame number, and ticks; it excludes pending input and host/transient buffers. The native state checks board/region/ROM CRC-32 and format/checksum, while the recorded behavior revision is not itself enforced. LibFuturo therefore needs its own continuation bookkeeping and session identity.
- Primary source links: [Nesturbator public header at the accepted pin](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L543-L761) and [state implementation](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L492-L613).
- Keep guest progress separate from host telemetry and durable save revisions. No new hash dependency, storage system, or snapshot-portability promise is justified by this phase.

</specifics>

<deferred>
## Deferred Ideas

- Durable snapshot files, process-restart recovery, crash/power-loss guarantees, and host storage policy.
- Battery-backed snapshot restore, its persistent-media generation effects, and expansion of media copy/import semantics.
- Cross-build, cross-version, cross-core, cross-platform, or different-instance compatibility.
- Additional profiles/cores, browser or hardware qualification, rewind, rollback, replay products, and netplay.
- Stable API/ABI, publication, release qualification, or changes to the independent v1.3 release gate.

</deferred>

---

*Phase: 11-in-process-snapshot-capture-and-restore*
*Context gathered: 2026-11-05*
