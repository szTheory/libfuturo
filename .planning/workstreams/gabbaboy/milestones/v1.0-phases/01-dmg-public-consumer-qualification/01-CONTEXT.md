# Phase 1: DMG Public Consumer Qualification - Context

**Gathered:** 2026-11-12
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify one optional GabbaBoy v0.3.0 DMG-CPU-B profile through LibFuturo's public source and relocated installed consumers on local macOS arm64. A host can query the exact profile, load a project-authored generated ROM, apply the established eight logical inputs at advance start, receive bounded indexed pixels and native stereo PCM, and observe accurate progress and refusal behavior. The source pin, generated fixture, build, installed artifacts, consumer results, required notices, and local-only evidence boundary are recorded. This is one vertical qualification, not a broad Game Boy, cross-platform, hosted-CI, hardware, or software-release claim.

</domain>

<decisions>
## Implementation Decisions

### Dependency and profile availability
- **D-01:** Add GabbaBoy as an optional statically linked core selected by `LIBFUTURO_ENABLE_GABBABOY`, default OFF. The canonical qualification route explicitly enables it. This follows the accepted Muhtari default-off pattern and preserves the base package's dependency surface.
- **D-02:** Pin released GabbaBoy v0.3.0 source commit `a3f3390451f9a893aa47475f15a722ada86daaa6`; verify source origin, exact revision, and clean contents before adding the upstream CMake project. Keep its MIT and required third-party notices with any installed artifacts. Do not assume a stable binary ABI or copy the emulator core.
- **D-03:** Expose only `gabbaboy-dmg-v1` with default configuration `gabbaboy-dmg-default`, for DMG-CPU-B. Do not infer CGB game support or advertise persistence, snapshots, hardware accuracy, or capabilities the route did not prove.

### Frame timing and logical input
- **D-04:** Advance one cumulative nominal 140,448-half-dot GabbaBoy frame interval per positive LibFuturo work unit and report only `LF_TIME_FRAME`; keep GabbaBoy half-dot ticks private and `core_ticks_valid` false. Do not require one native call to consume its entire request: GabbaBoy stops before an atomic instruction that cannot fit. Carry the residual privately, bounded below 48 half-dots for this DMG profile, into the next request; accept only normal `GBB_STOP_BUDGET` results and never report unconsumed ticks as guest progress. Publish a completed LibFuturo work unit only when the returned frame is fresh and its native completion timestamp advances by exactly 140,448 from the prior published frame. Publish exact steady cadence only after the feasibility check confirms 262,144/4,389 frames per second. Record the bootless startup boundary separately: the first VBlank occurs after 131,328 half-dots, then VBlank boundaries are one full frame budget apart.
- **D-05:** Preserve LibFuturo's existing eight-bit input order (A, B, Select, Start, Up, Down, Left, Right) and translate it explicitly to GabbaBoy's button enum. At each positive advance, queue changed button edges at the core's current guest timestamp. Queue press edges before one `STOP_WAKE` event when any button is newly pressed; queue releases as button-release events only. A GabbaBoy STOP result is resumable and must not become a permanent adapter halt. Do not add sub-frame public input.
- **D-06:** Do not report a completed frame or publish partial A/V unless one cumulative frame interval and valid outputs are established. Bounded instruction-tail debt may change an individual native request, but does not change the public one-frame work unit. An incomplete or stopped run leaves the caller's output spans untouched. A later input may resume a stopped DMG core. Do not claim rollback of core-internal progress that the public API cannot establish.

### Pixel and audio contract
- **D-07:** Copy the core's 160x144 one-byte DMG shade values as `LF_VIDEO_INDEX8`; palette conversion stays with the host.
- **D-08:** Preserve native 48 kHz interleaved stereo S16. Define `audio_capacity_samples`, `max_audio_samples_per_call`, and `audio_produced_samples` as scalar `int16_t` channel values in interleaved order. Counts and maxima must preserve complete channel groups; a stereo host derives frames by dividing by `audio_channels`. GabbaBoy's own audio capacity/count are frames, so convert explicitly between units and copy left/right fields; do not cast its frame structure to `int16_t[]`. Verify the conservative full-frame maximum of 804 stereo frames / 1,608 scalar values and capacity arithmetic, including the short-capacity no-write/no-progress boundary. Existing mono counts remain numerically unchanged.

### Fixture, consumer evidence, and limits
- **D-09:** Use a project-authored 32 KiB ROM-only fixture with source, license/provenance, and digest recorded. It must independently expose visible input mapping, frame progress, expected shades/audio, and resumable STOP wake behavior. Keep expected output literals separate from fixture-building logic and from the emulator implementation; source and relocated installed consumers call only public LibFuturo APIs.
- **D-10:** Integrate the new checks into the existing canonical LibFuturo check path and its fail-closed required-result inventory. Preserve the current workflow/job topology, existing Nesturbator and Muhtari API 7/default-off checks, and the API 8 NTSC/PAL regression route. No hosted run is claimed until exact tested-source/ref/workflow binding exists; no new workflow job, cache, sharding, dependency, or timeout increase is justified without measured value.
- **D-11:** Qualification is local macOS arm64 only. Do not run upstream/sibling CI or modify sibling repositories. No software tag, release, or publication is included; OpenGSD milestone versions are planning metadata and software 0.1.0 remains unpublished.

### Execution finding
- **D-12:** The exact-source probe showed that `GBB_STOP_BUDGET` may consume less than its requested budget when the next whole instruction does not fit; the pinned DMG instruction table's maximum normal instruction cost is 48 half-dots. Preserve the residual as private adapter debt and add it to the next nominal request. The adapter must validate normal budget status, non-overshoot, debt `<48`, fresh frame generation, and exact cumulative frame timestamp before publishing. STOPPED, OUTPUT_FULL, and all other statuses remain distinct and do not count as successful work. This clarifies D-04/D-06 based on direct execution evidence; it does not widen the selected profile or expose core ticks.

### the agent's Discretion
- Choose the small ROM instruction layout, fixture-builder representation, internal adapter organization, and test file split, provided the generated bytes are lawful, reproducible, and the independent public-consumer oracles cover D-04 through D-09.
- Use existing CMake, adapter, installed-consumer, bounded-command, and required-result patterns. Add no dependency for the fixture or verification harness.
- Run focused development checks first, followed by the relevant canonical local routes after the final changes. Keep every observable engineering check agent-run; no maintainer UAT is needed.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted scope and workflow
- `.planning/WORKFLOW.md` — rolling autonomous progress, phase discussion, agent-run verification, exact-source hosted CI, and release defaults.
- `.planning/PROJECT.md` — product direction, compatibility constraints, trusted in-process core model, optional core dependency surface, and dependency preferences.
- `.planning/PRODUCT-ROADMAP.md` — selected immediate GabbaBoy outcome and independent external-gate boundaries.
- `.planning/workstreams/gabbaboy/ROADMAP.md` — phase goal, success criteria, and non-negotiable implementation constraints.
- `.planning/workstreams/gabbaboy/REQUIREMENTS.md` — PROFILE-01/02/03, CONS-01, COMPAT-01, CI-01, and DOC-01.
- `.planning/workstreams/gabbaboy/MILESTONE-CONTEXT.md` and `.planning/workstreams/gabbaboy/research/v1.0-SUMMARY.md` — source pin, decision comparison, public-source evidence, and scope limits.

### Public contract and adapter patterns
- `include/libfuturo/libfuturo.h` — public profile, run, input, time-unit, and audio-count fields.
- `docs/contract.md` — input sampling, frame progress, INDEX8, preflight preservation, ownership, and status semantics.
- `docs/nesturbator-profile.md` and `docs/muhtari-profile.md` — profile-specific output, error, and evidence boundaries.
- `src/libfuturo_internal.h` — internal adapter dispatch surface and existing API conditionality.
- `src/nesturbator_adapter.c` and `src/muhtari_adapter.c` — profile declaration, frame advance, logical input, output validation, and caller-owned buffer patterns.

### Build, installed consumer, and verification
- `CMakeLists.txt` — default-off Muhtari configuration, source/installed tests, package exports, and required-result inventory.
- `cmake/NesturbatorProbe.cmake` and `cmake/MuhtariProbe.cmake` — exact public source acquisition and verification patterns.
- `tests/installed-consumer/CMakeLists.txt` and `tests/installed-consumer/relocate-consumer.sh` — consumer isolation, package identity, and relocation.
- `tests/installed-consumer/muhtari_fixture.h`, `tests/installed-consumer/muhtari_pal_oracle.h`, and `tests/installed-consumer/muhtari_pal.c` — generated fixture, separate literal oracle, and public-consumer behavior pattern.
- `cmake/ValidateRequiredResults.cmake` and `scripts/check.sh` — fail-closed required evidence, canonical local route, command bounds, and result identity.
- `.github/workflows/native.yml` — existing hosted workflow/job topology; do not infer a matching hosted source/ref from its presence.

### Pinned upstream evidence
- GabbaBoy v0.3.0 source: `https://github.com/szTheory/gabbaboy/tree/a3f3390451f9a893aa47475f15a722ada86daaa6` — frame-budget and input-event contracts, DMG shade format, stereo frame API, STOP_WAKE distinction, and fixture-load rules. Read the exact pinned header/source and support ledger before fixing measured profile values.
- GabbaBoy v0.3.0 support ledger: `https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/support/v0.3.0.md` — exact released profile support limits.
- GabbaBoy v0.3.0 license: `https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/LICENSE` — MIT grant and notice obligations.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/nesturbator_adapter.c` — demonstrates a thin real-core adapter with bounded one-frame execution and caller-owned video/audio output.
- `src/muhtari_adapter.c` — demonstrates profile/configuration selection, multiple video regions, input translation, and optional API-specific build paths.
- `cmake/NesturbatorProbe.cmake` — verifies canonical origin, full source revision, and clean fetched source before adding the upstream project.
- The installed Muhtari PAL consumer demonstrates a generated fixture, independent literal oracle, and public API checks reused across source and relocated installed packages.
- `scripts/check.sh` and `cmake/ValidateRequiredResults.cmake` already enforce canonical local checks and fail on absent or malformed required results.

### Established Patterns
- Keep each core's implementation in one canonical upstream dependency and use a thin local adapter; current CMake exports static linked cores with their installed package.
- Keep optional cores default-off to preserve the base package dependency set, while canonical qualification explicitly enables the selected core.
- Treat output limits and input sample time as profile properties; reject preflight failures before guest advancement or caller-buffer writes.
- Keep generated fixture logic, expected literal oracles, public consumer assertions, and exact artifact identity separate so one defect cannot make every layer agree incorrectly.

### Integration Points
- Add profile/configuration dispatch and a private state/adapter interface in `src/libfuturo_internal.h` and the central dispatcher.
- Add an exact-pinned optional GabbaBoy CMake acquisition path, static target, install/export metadata, license notices, source consumer, and relocated installed consumer.
- Extend CTest registration, required-test/target inventories, `scripts/check.sh`, and evidence validation without adding a workflow job.
- Clarify scalar interleaved audio-value counts in the public header and shared contract, plus the GabbaBoy DMG profile guide.

</code_context>

<specifics>
## Specific Ideas

- The user wants continuous progress through independent, worthwhile LibFuturo outcomes while external gates remain local to their routes. The current GabbaBoy outcome is unblocked and selected for this reason.
- Prefer the flatter package graph: keep GabbaBoy opt-in like Muhtari and do not duplicate the emulator implementation or add helper dependencies.
- Make pressed-button display patterns and a resumable STOP path visible to the consumer oracle, so the test catches wrong bit mapping and missing wake behavior rather than only echoing `sampled_buttons`.

</specifics>

<deferred>
## Deferred Ideas

- CGB-CPU-E, RGB555 output, CGB game-level coverage, and broad Game Boy compatibility.
- Sub-frame or half-dot public time/input APIs, wall-clock RTC catch-up, battery persistence, and machine snapshots.
- Linux, Windows, browser, hosted, and hardware qualification; software release, tag, or publication.
- Another core, profile, or consumer outcome beyond this exact DMG qualification.

</deferred>

---

*Phase: 1-DMG-Public-Consumer-Qualification*
*Context gathered: 2026-11-12*
