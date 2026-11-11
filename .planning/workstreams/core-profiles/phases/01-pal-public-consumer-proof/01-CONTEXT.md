# Phase 1: PAL Public Consumer Proof - Context

**Gathered:** 2026-11-11
**Status:** Ready for planning

<domain>
## Phase Boundary

Add one separately named Muhtari API 8 PAL joystick profile through LibFuturo's existing public API. Prove its metadata, complete video/audio output, timing, bounds and refusal behavior through source and relocated installed consumers on macOS arm64 while retaining API 7/default-off and API 8 NTSC behavior. Use the released Muhtari v0.12.0 source and generated project-owned content. PAL snapshots and battery saves remain unsupported. Native Linux/hosted qualification and user-facing support guidance belong to Phase 2.

</domain>

<decisions>
## Implementation Decisions

### Profile identity and configuration
- Give PAL its own public profile ID and joystick-default configuration ID using the current public `lf_*` fields; do not change the public ABI or common profile schema.
- Thread the selected profile identity through internal lookup, capability, create, load, metadata and advance paths. Metadata alone must never make an NTSC instance appear to be PAL.
- Keep API 7's NTSC-only profile and the API 8 NTSC selectors, defaults, configuration and snapshot behavior unchanged. Reject unknown and cross-profile configuration IDs.
- **Tradeoff:** Profile-aware internal routing adds a small amount of explicit branching, while changing shared NTSC constants or creating a second adapter would risk divergence and compatibility regressions.

### Video, audio and cadence oracle
- Use Muhtari v0.12.0 at the exact release commit selected by the milestone. Validate PAL's 320x292 INDEX8 geometry, 3,546,894/71,051 frame rate, 48 kHz mono S16 audio and 962-sample maximum through the public consumer.
- Build an independent deterministic oracle for the generated A78 fixture. Check all 292 rows, literal pixel and PCM samples, the initial partial interval, and enough successive frames to observe both 961- and 962-sample outputs and fractional carry.
- Do not infer correctness from metadata or upstream diagnostic hashes for different content. Keep project-owned generated fixture bytes and oracle inputs attributable to this project.
- **Tradeoff:** Exact sample/frame checks catch timing and extent drift that a metadata-only smoke test misses; the oracle should stay bounded to the generated fixture so it does not imply retail-game compatibility.

### Refusal, state preservation and consumer evidence
- Refuse unknown or cross-profile configurations, undersized output spans and every PAL snapshot discovery/read/restore request before guest progress or caller-buffer mutation.
- Exercise a failed PAL load against an already live NTSC session and prove the old session's continuation and output remain intact.
- Reuse the same PAL public-consumer oracle in separate source and relocated installed routes. Retain evidence binding the pinned core, LibFuturo source/build, profile/configuration, generated fixture, consumer binaries and results; ensure installed execution loads from the relocated prefix.
- Keep the existing API 7 unavailable-PAL control and API 8 NTSC snapshot suite as regressions. Do not add battery-save or recovery capability to PAL.
- **Tradeoff:** Two consumer routes cost build time but establish that the shipped package behaves like the source tree. Do not duplicate the oracle or add a second harness.

### Agent discretion
- Choose the smallest maintainable internal profile-routing shape that satisfies the existing API. Reuse current adapter, fixture, consumer, relocation and evidence patterns where they fit; avoid a new dependency.
- Derive the exact literal PAL fixture expectations from the pinned released source and independent reasoning, then verify them through the public consumer. No additional upstream research is needed unless implementation uncovers a specific unanswered behavior.
- Use focused development checks first, followed by the complete canonical API 8 source/installed route and API 7/default-off regression after final changes. Do not call a focused result full qualification.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/synthetic.c`: current Muhtari profile gate, configuration routing, instance creation and capabilities.
- `src/muhtari_adapter.c`: Muhtari metadata, buffer allocation, media region/load, advance and NTSC snapshot gate.
- `tests/installed-consumer/muhtari_snapshot.c`: API 8 public-consumer pattern; keep its NTSC snapshot coverage intact.
- `tests/installed-consumer/muhtari_session.c`: exact metadata, output guard, refusal and continuation-preservation patterns.
- `tests/installed-consumer/muhtari_fixture.h`: generated project-owned fixture construction.
- `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh`, and `tests/installed-consumer/relocate-muhtari-api8.sh`: source/installed registration, relocated-prefix checks and identity-bound reports.
- `scripts/check-muhtari-api8.sh`: canonical API 8 route and required-test inventory; `scripts/check.sh`: API 7/default-off regression.

### Established Patterns
- API 8 profile lookup, configuration resolution, capabilities and creation currently assume one NTSC profile. Carry identity through these operations rather than changing only reported metadata.
- Adapter geometry, rates and buffers are currently NTSC-sized. PAL's extent and maximum audio capacity must agree across metadata, allocation, runtime validation and output lengths.
- Installed-consumer tests use public LibFuturo APIs and relocation checks to detect accidental source-tree/library resolution.

### Integration Points
- Add the PAL profile and default configuration to the profile/dispatcher routing while preserving the API 7 profile gate.
- Extend both API 8 source and relocated-installed test registrations and their required inventories; retain NTSC battery snapshot cases unchanged.
- Keep one PAL oracle shared by both consumer routes and bind the resulting evidence to exact inputs and artifacts.

</code_context>

<specifics>
## Specific Ideas

- The exact current released Muhtari source and all timing, fixture and support limits are captured in the milestone's `RESEARCH.md` and `MILESTONE-CONTEXT.md`.
- The phase is a real public-consumer outcome, not only a profile metadata edit. Complete source and relocated installed behavior are both required.
</specifics>

<deferred>
## Deferred Ideas

PAL snapshots or battery saves, crash/power-loss recovery, browser playback, hardware calibration, retail-game claims, other Muhtari profiles, new public API/ABI fields, and native Linux/hosted qualification are outside this phase. Phase 2 owns canonical qualification and truthful support guidance; its exact-source remote gate remains separate from this local implementation.
</deferred>
