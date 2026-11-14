# Phase 2: CGB Public Consumer Qualification - Context

**Gathered:** 2026-11-13
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify one optional GabbaBoy v0.3.0 CGB-CPU-E software profile through LibFuturo's public API in source and relocated installed consumers on local macOS arm64. The profile admits generated 32 KiB ROM-only content, follows the ROM header's native CGB or DMG-compatibility mode, reports bounded 160x144 RGB24 and stereo PCM, and preserves existing DMG and other-core routes. This phase does not establish CGB game-level compatibility, physical hardware accuracy, persistence, other targets, hosted qualification, or a user-facing player.

</domain>

<decisions>
## Implementation Decisions

### Content admission and execution mode

- **D-01:** Keep the first LibFuturo CGB content matrix to generated 32 KiB ROM-only fixtures with no external RAM, battery or RTC. The pinned core supports a wider mapper/size matrix, but LibFuturo has no save-persistence contract for this profile; accepting save-capable cartridges would imply a retention behavior this phase does not provide.
- **D-02:** Use `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` for the CGB-CPU-E software model. The `$143` ROM header selects native CGB or DMG-compatibility mode; do not add a host toggle. Generate one fixture for each mode and reject PGB/unsupported execution mode before committing a replacement load.
- **D-03:** The profile content limit is 32,768 bytes for this selected matrix. The core's broader mapper support remains a future outcome with explicit save semantics and its own evidence.

### RGB555-to-RGB24 transport

- **D-04:** Preserve the existing byte-oriented LibFuturo output contract. Use per-instance, aligned native RGB555 scratch storage to call `gbb_copy_frame_rgb555`, then convert rows into caller-owned R/G/B bytes. Expand each five-bit channel with `(c << 3) | (c >> 2)`. Apply no color correction.
- **D-05:** Report 160x144 `LF_VIDEO_RGB24`, three bytes per pixel, minimum stride 480 bytes, and required byte extent `(height - 1) * stride + width * 3`. Check arithmetic, capacity and audio capacity before guest work; preserve row padding and caller spans for rejected preflight requests.

### Frame, input and audio behavior

- **D-06:** Keep `LF_TIME_FRAME` work and advance-start logical input. Use the documented 140,448 master-half-dot frame interval, while verifying CGB speed-switch, instruction-tail and output bounds from the pinned profile before reusing any DMG maximum constants. Do not publish GabbaBoy half-dots through the NES-specific tick unit.
- **D-07:** Preserve native 48 kHz interleaved stereo S16. Capacities, maximums and produced counts remain scalar channel values, with complete stereo pairs and no mixdown.

### Consumer evidence and iteration

- **D-08:** Extend the existing source and relocated installed consumer routes and the fail-closed GabbaBoy result validator. Record separate CGB profile/configuration and result rows; preserve the DMG route's CGB-header refusal controls. The installed consumer must remain unable to reach checkout/build paths.
- **D-09:** Use generated fixtures with recorded source, rights and digest plus independent literal color, progress, input and audio expectations. Add negative controls for wrong RGB conversion/channel order, mode, counts, bounds and identity. A core-versus-adapter comparison may help diagnose failures but cannot be the only oracle.
- **D-10:** Use focused CGB checks during implementation, followed by one final `scripts/check.sh` route and the existing Muhtari API 8 compatibility route. The prior local CTest total was about 257 seconds, but GabbaBoy's individual cases were short; this does not justify a new job, cache, sharding or parallelism change. Hosted execution remains conditional on exact tested-source/ref/workflow binding.
- **D-11:** Keep GabbaBoy optional/default-off, add no dependency, public enum value, struct/ABI change, separate CI job, software release, tag, publication, or user-facing app. Assess release suitability at milestone close.

### the agent's Discretion

- The exact generated ROM instruction layout, fixture helper factoring, source/installed report field names, and decomposition of focused tests, provided all selected identity, oracle, mode, buffer and compatibility controls remain explicit.
- Internal helper layout may be shared between DMG and CGB only where the profile-specific bounds and output formats stay clear; do not broaden the DMG profile's admitted content or change its result markers.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Milestone scope and workflow
- `.planning/workstreams/gabbaboy/ROADMAP.md` — Phase 2 goal, success criteria and fixed boundaries.
- `.planning/workstreams/gabbaboy/REQUIREMENTS.md` — the ten v1.1 requirements and exact traceability.
- `.planning/workstreams/gabbaboy/MILESTONE-CONTEXT.md` — selection rationale, alternatives and milestone-wide exclusions.
- `.planning/WORKFLOW.md` — delegation checkpoints, verification and CI/release rules.
- `.planning/workstreams/gabbaboy/milestones/v1.0-phases/01-dmg-public-consumer-qualification/01-CONTEXT.md` — existing DMG decisions and reused patterns.

### Public interface and adapters
- `include/libfuturo/libfuturo.h` — stable-in-this-checkout video formats, byte strides, run spans and profile metadata.
- `docs/gabbaboy-profile.md` — current DMG profile, cadence/audio semantics, identity and package guidance to extend without changing DMG claims.
- `src/gabbaboy_adapter.c` — current DMG profile registration, input, load, timing and output behavior.
- `src/nesturbator_adapter.c` — existing RGB24 metadata and caller-output patterns.
- `CMakeLists.txt` — optional dependency, profile/build fingerprint, source consumer, package and relocated consumer route.

### Pinned core behavior
- `build/check/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h` — exact v0.3.0 public C API, CGB profile, ROM and frame-call contracts.
- `build/check/_deps/gabbaboy-src/docs/native-integration.md` — profile modes, RGB555 alignment/stride/capacity, conversion and CGB timing guidance.
- `build/check/_deps/gabbaboy-src/docs/cgb-profile.md` — model limits and software-evidence classes.
- `build/check/_deps/gabbaboy-src/docs/support/v0.3.0.md` — explicit absence of CGB game-level evidence.

### Fixture, oracle and evidence validator
- `tests/fixtures/gabbaboy/README.md` — owned fixture provenance and generation.
- `tests/installed-consumer/gabbaboy_session.c` — public-boundary DMG consumer and refusal controls.
- `tests/installed-consumer/gabbaboy_fixture.h` — generated ROM construction.
- `tests/installed-consumer/gabbaboy_oracle.h` — independent output expectations.
- `cmake/ValidateGabbaBoyResults.cmake` — exact source/installed evidence pairing and fail-closed validation.
- `cmake/ExpectGabbaBoyOracleFailure.cmake` — wrong-oracle negative controls.
- `scripts/check.sh` — canonical local route, required-result inventory and scoped identity record.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- The GabbaBoy static source dependency, default-off option, profile dispatch and DMG adapter already provide the CGB build and lifecycle foundation.
- The installed public consumer, owned generated ROM helpers, literal oracle and result-control harness can be extended to exercise the CGB profile without exposing private GabbaBoy headers to the consumer.
- `LF_VIDEO_RGB24` and byte-ordered R/G/B output already exist in the public API and are used by the Nesturbator adapter.

### Established Patterns
- Optional real-core integrations are compiled only when explicitly enabled; the default library remains free of the dependency.
- Source and relocated installed consumers share a fixture/oracle but independently prove the public package boundary; installed execution runs without checkout/build access.
- Required CTest result rows bind source, fixture, profile and package identities. Negative controls must reject altered color, mode, counts and substituted artifacts.
- Audio counts remain scalar interleaved channel values; complete stereo pairs are required.

### Integration Points
- `src/gabbaboy_adapter.c` currently hardcodes DMG creation, shade-index format, 32 KiB load checks and one profile identity. Add CGB-specific state/metadata without widening DMG behavior.
- `CMakeLists.txt`, `cmake/ValidateGabbaBoyResults.cmake` and `scripts/check.sh` currently name the DMG profile in fingerprints, result rows and report identities; add distinct CGB evidence while retaining existing DMG rows.
- `docs/gabbaboy-profile.md` is the public consumer guide and must distinguish exact CGB fixture proof from the unqualified game/hardware claims.
</code_context>

<specifics>
## Specific Ideas

- The selected color expansion is `(c << 3) | (c >> 2)` for each RGB555 channel, written as explicit R, G, B bytes.
- The CGB core requires aligned `uint16_t` RGB555 output and a minimum 320-byte native row; the LibFuturo caller buffer is byte-oriented, so use typed scratch rather than narrowing caller alignment/stride rules.
- Keep the profile useful as a bounded generated-content proof while describing clearly that this does not establish a CGB game library.
</specifics>

<deferred>
## Deferred Ideas

- CGB game-level, physical hardware and perceptual color/audio qualification — no selected lawful title or such oracle is part of this phase.
- Battery persistence, RTC wall-clock catch-up, snapshots and broader mapper admission — require separate host semantics and evidence.
- A CGB or multi-core dogfood player — this SDK milestone creates no `.app` and does not replace the blocked A78 app release path.
- Browser, Linux, Windows, hosted and additional core/model qualification — preserve route-local evidence gates.
</deferred>

---

*Phase: 2-CGB Public Consumer Qualification*
*Context gathered: 2026-11-13*
